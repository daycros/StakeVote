;; title: StakeVote
;; version: 1.0.0
;; summary: Stake-based decision protocol for crypto community coordination
;; description: A decentralized voting system where voting power is proportional to staked tokens.
;;              Users can stake STX, create proposals, and vote with their staked balance.

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_INSUFFICIENT_STAKE (err u101))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u102))
(define-constant ERR_VOTING_ENDED (err u103))
(define-constant ERR_VOTING_NOT_ENDED (err u104))
(define-constant ERR_ALREADY_VOTED (err u105))
(define-constant ERR_INVALID_AMOUNT (err u106))
(define-constant ERR_PROPOSAL_ALREADY_EXECUTED (err u107))
(define-constant ERR_NO_STAKE (err u108))

;; Minimum stake required to create a proposal (1 STX)
(define-constant MIN_PROPOSAL_STAKE u1000000)

;; Voting period in blocks (approximately 1 week at 10 min/block)
(define-constant VOTING_PERIOD u1008)

;; data vars
(define-data-var proposal-count uint u0)

;; data maps

;; Track user stakes
(define-map stakes
    principal
    {
        amount: uint,
        staked-at: uint
    }
)

;; Track proposals
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        executed: bool
    }
)

;; Track user votes on proposals
(define-map votes
    { proposal-id: uint, voter: principal }
    {
        vote-for: bool,
        voting-power: uint
    }
)

;; public functions

;; Stake STX tokens
(define-public (stake (amount uint))
    (let
        (
            (current-stake (default-to { amount: u0, staked-at: u0 } (map-get? stakes tx-sender)))
            (new-amount (+ (get amount current-stake) amount))
        )
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (ok (map-set stakes tx-sender {
            amount: new-amount,
            staked-at: stacks-block-height
        }))
    )
)

;; Unstake STX tokens
(define-public (unstake (amount uint))
    (let
        (
            (current-stake (unwrap! (map-get? stakes tx-sender) ERR_NO_STAKE))
            (staked-amount (get amount current-stake))
            (new-amount (- staked-amount amount))
        )
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (>= staked-amount amount) ERR_INSUFFICIENT_STAKE)
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        (if (is-eq new-amount u0)
            (ok (map-delete stakes tx-sender))
            (ok (map-set stakes tx-sender {
                amount: new-amount,
                staked-at: (get staked-at current-stake)
            }))
        )
    )
)

;; Create a new proposal
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)))
    (let
        (
            (proposal-id (+ (var-get proposal-count) u1))
            (user-stake (get-stake tx-sender))
        )
        (asserts! (>= user-stake MIN_PROPOSAL_STAKE) ERR_INSUFFICIENT_STAKE)
        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            start-block: stacks-block-height,
            end-block: (+ stacks-block-height VOTING_PERIOD),
            votes-for: u0,
            votes-against: u0,
            executed: false
        })
        (var-set proposal-count proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
            (voting-power (get-stake tx-sender))
            (current-votes-for (get votes-for proposal))
            (current-votes-against (get votes-against proposal))
        )
        (asserts! (> voting-power u0) ERR_INSUFFICIENT_STAKE)
        (asserts! (<= stacks-block-height (get end-block proposal)) ERR_VOTING_ENDED)
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) ERR_ALREADY_VOTED)

        ;; Record the vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { vote-for: vote-for, voting-power: voting-power }
        )

        ;; Update proposal vote counts
        (ok (map-set proposals proposal-id
            (merge proposal {
                votes-for: (if vote-for (+ current-votes-for voting-power) current-votes-for),
                votes-against: (if vote-for current-votes-against (+ current-votes-against voting-power))
            })
        ))
    )
)

;; Execute a proposal (mark as executed after voting ends)
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
        )
        (asserts! (> stacks-block-height (get end-block proposal)) ERR_VOTING_NOT_ENDED)
        (asserts! (not (get executed proposal)) ERR_PROPOSAL_ALREADY_EXECUTED)
        (ok (map-set proposals proposal-id
            (merge proposal { executed: true })
        ))
    )
)

;; read only functions

;; Get user's staked amount
(define-read-only (get-stake (user principal))
    (default-to u0 (get amount (map-get? stakes user)))
)

;; Get stake details
(define-read-only (get-stake-details (user principal))
    (map-get? stakes user)
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get proposal count
(define-read-only (get-proposal-count)
    (ok (var-get proposal-count))
)

;; Get user's vote on a proposal
(define-read-only (get-user-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Check if proposal passed
(define-read-only (proposal-passed (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (ok (> (get votes-for proposal) (get votes-against proposal)))
        ERR_PROPOSAL_NOT_FOUND
    )
)

;; Get proposal result
(define-read-only (get-proposal-result (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (ok {
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal),
            passed: (> (get votes-for proposal) (get votes-against proposal)),
            ended: (> stacks-block-height (get end-block proposal)),
            executed: (get executed proposal)
        })
        ERR_PROPOSAL_NOT_FOUND
    )
)
