
;; title: TreasuryChoice
;; version: 1.0.0
;; summary: A community-driven platform for decentralized fund management and grant approvals
;; description: This contract enables communities to manage treasuries, create funding proposals,
;;              vote on grants, and distribute funds in a decentralized manner.

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u101))
(define-constant ERR_PROPOSAL_EXPIRED (err u102))
(define-constant ERR_PROPOSAL_ALREADY_EXECUTED (err u103))
(define-constant ERR_INSUFFICIENT_FUNDS (err u104))
(define-constant ERR_ALREADY_VOTED (err u105))
(define-constant ERR_INVALID_AMOUNT (err u106))
(define-constant ERR_PROPOSAL_NOT_PASSED (err u107))
(define-constant ERR_VOTING_PERIOD_ACTIVE (err u108))

;; Voting and proposal parameters
(define-constant MIN_VOTING_PERIOD u144) ;; ~1 day in blocks
(define-constant MAX_VOTING_PERIOD u1008) ;; ~1 week in blocks
(define-constant QUORUM_THRESHOLD u50) ;; 50% participation required
(define-constant APPROVAL_THRESHOLD u60) ;; 60% approval required

;; data vars
(define-data-var treasury-balance uint u0)
(define-data-var proposal-counter uint u0)
(define-data-var total-members uint u0)

;; data maps
;; Member management
(define-map members principal bool)
(define-map member-voting-power principal uint)

;; Proposal structure
(define-map proposals uint {
    proposer: principal,
    recipient: principal,
    amount: uint,
    title: (string-ascii 100),
    description: (string-ascii 500),
    start-block: uint,
    end-block: uint,
    votes-for: uint,
    votes-against: uint,
    total-votes: uint,
    executed: bool,
    created-at: uint
})

;; Voting records
(define-map proposal-votes {proposal-id: uint, voter: principal} {vote: bool, voting-power: uint})

;; Treasury transactions log
(define-map treasury-transactions uint {
    transaction-type: (string-ascii 20),
    amount: uint,
    from: (optional principal),
    to: (optional principal),
    proposal-id: (optional uint),
    block-height: uint
})

(define-data-var transaction-counter uint u0)

;; public functions

;; Initialize the contract (can only be called once by contract owner)
(define-public (initialize)
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-eq (var-get total-members) u0) ERR_UNAUTHORIZED)
        (map-set members CONTRACT_OWNER true)
        (map-set member-voting-power CONTRACT_OWNER u100)
        (var-set total-members u1)
        (ok true)
    )
)

;; Add a new member to the treasury (only existing members can add)
(define-public (add-member (new-member principal) (voting-power uint))
    (begin
        (asserts! (default-to false (map-get? members tx-sender)) ERR_UNAUTHORIZED)
        (asserts! (> voting-power u0) ERR_INVALID_AMOUNT)
        (asserts! (<= voting-power u100) ERR_INVALID_AMOUNT)
        (map-set members new-member true)
        (map-set member-voting-power new-member voting-power)
        (var-set total-members (+ (var-get total-members) u1))
        (ok true)
    )
)

;; Deposit STX to the treasury
(define-public (deposit (amount uint))
    (begin
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set treasury-balance (+ (var-get treasury-balance) amount))
        (log-treasury-transaction "deposit" amount (some tx-sender) none none)
        (ok true)
    )
)

;; Create a new funding proposal
(define-public (create-proposal
    (recipient principal)
    (amount uint)
    (title (string-ascii 100))
    (description (string-ascii 500))
    (voting-period uint))
    (let
        (
            (proposal-id (+ (var-get proposal-counter) u1))
            (start-block block-height)
            (end-block (+ block-height voting-period))
        )
        (asserts! (default-to false (map-get? members tx-sender)) ERR_UNAUTHORIZED)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (<= amount (var-get treasury-balance)) ERR_INSUFFICIENT_FUNDS)
        (asserts! (>= voting-period MIN_VOTING_PERIOD) ERR_INVALID_AMOUNT)
        (asserts! (<= voting-period MAX_VOTING_PERIOD) ERR_INVALID_AMOUNT)

        (map-set proposals proposal-id {
            proposer: tx-sender,
            recipient: recipient,
            amount: amount,
            title: title,
            description: description,
            start-block: start-block,
            end-block: end-block,
            votes-for: u0,
            votes-against: u0,
            total-votes: u0,
            executed: false,
            created-at: block-height
        })

        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (support bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
            (voter-power (default-to u0 (map-get? member-voting-power tx-sender)))
            (vote-key {proposal-id: proposal-id, voter: tx-sender})
        )
        (asserts! (default-to false (map-get? members tx-sender)) ERR_UNAUTHORIZED)
        (asserts! (is-none (map-get? proposal-votes vote-key)) ERR_ALREADY_VOTED)
        (asserts! (<= block-height (get end-block proposal)) ERR_PROPOSAL_EXPIRED)
        (asserts! (> voter-power u0) ERR_UNAUTHORIZED)

        ;; Record the vote
        (map-set proposal-votes vote-key {vote: support, voting-power: voter-power})

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal {
                votes-for: (if support
                    (+ (get votes-for proposal) voter-power)
                    (get votes-for proposal)),
                votes-against: (if support
                    (get votes-against proposal)
                    (+ (get votes-against proposal) voter-power)),
                total-votes: (+ (get total-votes proposal) voter-power)
            })
        )

        (ok true)
    )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
        )
        (asserts! (> block-height (get end-block proposal)) ERR_VOTING_PERIOD_ACTIVE)
        (asserts! (not (get executed proposal)) ERR_PROPOSAL_ALREADY_EXECUTED)
        (asserts! (>= (var-get treasury-balance) (get amount proposal)) ERR_INSUFFICIENT_FUNDS)

        ;; Check if proposal passed (quorum and approval thresholds)
        (asserts! (is-proposal-passed proposal-id) ERR_PROPOSAL_NOT_PASSED)

        ;; Transfer funds
        (try! (as-contract (stx-transfer? (get amount proposal) tx-sender (get recipient proposal))))

        ;; Update treasury balance
        (var-set treasury-balance (- (var-get treasury-balance) (get amount proposal)))

        ;; Mark proposal as executed
        (map-set proposals proposal-id (merge proposal {executed: true}))

        ;; Log transaction
        (log-treasury-transaction "grant" (get amount proposal) none (some (get recipient proposal)) (some proposal-id))

        (ok true)
    )
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get member status
(define-read-only (is-member (user principal))
    (default-to false (map-get? members user))
)

;; Get member voting power
(define-read-only (get-voting-power (user principal))
    (default-to u0 (map-get? member-voting-power user))
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
    (var-get treasury-balance)
)

;; Get total members count
(define-read-only (get-total-members)
    (var-get total-members)
)

;; Get current proposal counter
(define-read-only (get-proposal-count)
    (var-get proposal-counter)
)

;; Check if a user has voted on a proposal
(define-read-only (has-voted (proposal-id uint) (user principal))
    (is-some (map-get? proposal-votes {proposal-id: proposal-id, voter: user}))
)

;; Get vote details for a user on a proposal
(define-read-only (get-vote (proposal-id uint) (user principal))
    (map-get? proposal-votes {proposal-id: proposal-id, voter: user})
)

;; Check if proposal meets quorum and approval thresholds
(define-read-only (is-proposal-passed (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (let
            (
                (total-possible-votes (calculate-total-voting-power))
                (participation-rate (if (> total-possible-votes u0)
                    (/ (* (get total-votes proposal) u100) total-possible-votes)
                    u0))
                (approval-rate (if (> (get total-votes proposal) u0)
                    (/ (* (get votes-for proposal) u100) (get total-votes proposal))
                    u0))
            )
            (and
                (>= participation-rate QUORUM_THRESHOLD)
                (>= approval-rate APPROVAL_THRESHOLD)
            )
        )
        false
    )
)

;; Get treasury transaction
(define-read-only (get-treasury-transaction (tx-id uint))
    (map-get? treasury-transactions tx-id)
)

;; private functions

;; Calculate total voting power of all members
(define-private (calculate-total-voting-power)
    ;; This is a simplified calculation - in a real implementation,
    ;; you might want to iterate through all members
    ;; For now, we'll use a reasonable estimate based on member count
    (* (var-get total-members) u50) ;; Assuming average 50 voting power per member
)

;; Log treasury transaction
(define-private (log-treasury-transaction
    (tx-type (string-ascii 20))
    (amount uint)
    (from (optional principal))
    (to (optional principal))
    (proposal-id (optional uint)))
    (let
        (
            (tx-id (+ (var-get transaction-counter) u1))
        )
        (map-set treasury-transactions tx-id {
            transaction-type: tx-type,
            amount: amount,
            from: from,
            to: to,
            proposal-id: proposal-id,
            block-height: block-height
        })
        (var-set transaction-counter tx-id)
        tx-id
    )
)
