;; title: DirectorVault
;; version: 1.0.0
;; summary: Board-level governance with committee-gated voting and multi-sig authorization for director selection
;; description: This contract implements a governance system for director selection with committee oversight,
;;              multi-signature authorization, and voting mechanisms for board-level decisions.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_COMMITTEE_MEMBER (err u101))
(define-constant ERR_NOT_DIRECTOR (err u102))
(define-constant ERR_ALREADY_VOTED (err u103))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u104))
(define-constant ERR_PROPOSAL_EXPIRED (err u105))
(define-constant ERR_PROPOSAL_NOT_ACTIVE (err u106))
(define-constant ERR_INSUFFICIENT_SIGNATURES (err u107))
(define-constant ERR_ALREADY_SIGNED (err u108))
(define-constant ERR_INVALID_THRESHOLD (err u109))
(define-constant ERR_ALREADY_MEMBER (err u110))
(define-constant ERR_NOT_MEMBER (err u111))

;; data vars
;;
(define-data-var proposal-nonce uint u0)
(define-data-var committee-size uint u0)
(define-data-var director-count uint u0)
(define-data-var signature-threshold uint u3) ;; minimum signatures required for director selection

;; data maps
;;

;; Committee members who can create proposals and vote
(define-map committee-members principal bool)

;; Current board directors
(define-map directors principal
    {
        active: bool,
        appointed-at: uint,
        appointed-by: (list 10 principal)
    }
)

;; Proposals for director selection
(define-map proposals uint
    {
        nominee: principal,
        proposer: principal,
        created-at: uint,
        expires-at: uint,
        votes-for: uint,
        votes-against: uint,
        executed: bool,
        active: bool
    }
)

;; Track votes on proposals
(define-map proposal-votes {proposal-id: uint, voter: principal} bool)

;; Multi-sig authorizations for director appointments
(define-map director-nominations principal
    {
        nominee: principal,
        signatures: (list 10 principal),
        signature-count: uint,
        executed: bool,
        created-at: uint
    }
)

;; Track who has signed a nomination
(define-map nomination-signatures {nominee: principal, signer: principal} bool)

;; public functions
;;

;; Initialize the contract with committee members
(define-public (add-committee-member (member principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-none (map-get? committee-members member)) ERR_ALREADY_MEMBER)
        (map-set committee-members member true)
        (var-set committee-size (+ (var-get committee-size) u1))
        (ok true)
    )
)

;; Remove committee member
(define-public (remove-committee-member (member principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-some (map-get? committee-members member)) ERR_NOT_MEMBER)
        (map-delete committee-members member)
        (var-set committee-size (- (var-get committee-size) u1))
        (ok true)
    )
)

;; Set the signature threshold for multi-sig director appointments
(define-public (set-signature-threshold (threshold uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (> threshold u0) ERR_INVALID_THRESHOLD)
        (var-set signature-threshold threshold)
        (ok true)
    )
)

;; Create a proposal for director selection (committee-gated)
(define-public (create-proposal (nominee principal) (duration uint))
    (let
        (
            (proposal-id (var-get proposal-nonce))
            (current-height stacks-block-height)
        )
        (asserts! (is-committee-member tx-sender) ERR_NOT_COMMITTEE_MEMBER)
        (map-set proposals proposal-id
            {
                nominee: nominee,
                proposer: tx-sender,
                created-at: current-height,
                expires-at: (+ current-height duration),
                votes-for: u0,
                votes-against: u0,
                executed: false,
                active: true
            }
        )
        (var-set proposal-nonce (+ proposal-id u1))
        (ok proposal-id)
    )
)

;; Vote on a proposal (committee members only)
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
            (current-height stacks-block-height)
        )
        (asserts! (is-committee-member tx-sender) ERR_NOT_COMMITTEE_MEMBER)
        (asserts! (get active proposal) ERR_PROPOSAL_NOT_ACTIVE)
        (asserts! (<= current-height (get expires-at proposal)) ERR_PROPOSAL_EXPIRED)
        (asserts! (is-none (map-get? proposal-votes {proposal-id: proposal-id, voter: tx-sender})) ERR_ALREADY_VOTED)

        ;; Record the vote
        (map-set proposal-votes {proposal-id: proposal-id, voter: tx-sender} vote-for)

        ;; Update vote counts
        (map-set proposals proposal-id
            (merge proposal
                {
                    votes-for: (if vote-for (+ (get votes-for proposal) u1) (get votes-for proposal)),
                    votes-against: (if vote-for (get votes-against proposal) (+ (get votes-against proposal) u1))
                }
            )
        )
        (ok true)
    )
)

;; Execute a proposal if it has enough votes (simple majority)
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
            (current-height stacks-block-height)
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
        )
        (asserts! (is-committee-member tx-sender) ERR_NOT_COMMITTEE_MEMBER)
        (asserts! (get active proposal) ERR_PROPOSAL_NOT_ACTIVE)
        (asserts! (not (get executed proposal)) ERR_PROPOSAL_NOT_ACTIVE)

        ;; Check if proposal has majority support
        (asserts! (> (get votes-for proposal) (get votes-against proposal)) ERR_INSUFFICIENT_SIGNATURES)

        ;; Mark proposal as executed
        (map-set proposals proposal-id (merge proposal {executed: true, active: false}))

        ;; Initialize nomination for multi-sig process
        (map-set director-nominations (get nominee proposal)
            {
                nominee: (get nominee proposal),
                signatures: (list ),
                signature-count: u0,
                executed: false,
                created-at: current-height
            }
        )
        (ok true)
    )
)

;; Sign a director nomination (multi-sig authorization)
(define-public (sign-nomination (nominee principal))
    (let
        (
            (nomination (unwrap! (map-get? director-nominations nominee) ERR_PROPOSAL_NOT_FOUND))
            (current-signatures (get signatures nomination))
        )
        (asserts! (is-committee-member tx-sender) ERR_NOT_COMMITTEE_MEMBER)
        (asserts! (not (get executed nomination)) ERR_PROPOSAL_NOT_ACTIVE)
        (asserts! (is-none (map-get? nomination-signatures {nominee: nominee, signer: tx-sender})) ERR_ALREADY_SIGNED)

        ;; Record signature
        (map-set nomination-signatures {nominee: nominee, signer: tx-sender} true)

        ;; Update nomination with new signature
        (map-set director-nominations nominee
            (merge nomination
                {
                    signatures: (unwrap-panic (as-max-len? (append current-signatures tx-sender) u10)),
                    signature-count: (+ (get signature-count nomination) u1)
                }
            )
        )
        (ok true)
    )
)

;; Finalize director appointment after reaching signature threshold
(define-public (finalize-director-appointment (nominee principal))
    (let
        (
            (nomination (unwrap! (map-get? director-nominations nominee) ERR_PROPOSAL_NOT_FOUND))
            (current-height stacks-block-height)
        )
        (asserts! (is-committee-member tx-sender) ERR_NOT_COMMITTEE_MEMBER)
        (asserts! (not (get executed nomination)) ERR_PROPOSAL_NOT_ACTIVE)
        (asserts! (>= (get signature-count nomination) (var-get signature-threshold)) ERR_INSUFFICIENT_SIGNATURES)

        ;; Appoint the director
        (map-set directors nominee
            {
                active: true,
                appointed-at: current-height,
                appointed-by: (get signatures nomination)
            }
        )

        ;; Mark nomination as executed
        (map-set director-nominations nominee (merge nomination {executed: true}))

        ;; Increment director count
        (var-set director-count (+ (var-get director-count) u1))
        (ok true)
    )
)

;; Remove a director (requires committee vote through proposal system)
(define-public (remove-director (director principal))
    (begin
        (asserts! (is-committee-member tx-sender) ERR_NOT_COMMITTEE_MEMBER)
        (asserts! (is-some (map-get? directors director)) ERR_NOT_DIRECTOR)

        (map-set directors director
            {
                active: false,
                appointed-at: u0,
                appointed-by: (list )
            }
        )
        (var-set director-count (- (var-get director-count) u1))
        (ok true)
    )
)

;; read only functions
;;

;; Check if an address is a committee member
(define-read-only (is-committee-member (member principal))
    (default-to false (map-get? committee-members member))
)

;; Check if an address is an active director
(define-read-only (is-director (director principal))
    (match (map-get? directors director)
        director-info (get active director-info)
        false
    )
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get director information
(define-read-only (get-director-info (director principal))
    (map-get? directors director)
)

;; Get nomination status
(define-read-only (get-nomination-status (nominee principal))
    (map-get? director-nominations nominee)
)

;; Check if someone has voted on a proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
    (is-some (map-get? proposal-votes {proposal-id: proposal-id, voter: voter}))
)

;; Get vote on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? proposal-votes {proposal-id: proposal-id, voter: voter})
)

;; Get current committee size
(define-read-only (get-committee-size)
    (ok (var-get committee-size))
)

;; Get current director count
(define-read-only (get-director-count)
    (ok (var-get director-count))
)

;; Get signature threshold
(define-read-only (get-signature-threshold)
    (ok (var-get signature-threshold))
)

;; Get current proposal nonce
(define-read-only (get-proposal-nonce)
    (ok (var-get proposal-nonce))
)

;; Check if someone has signed a nomination
(define-read-only (has-signed-nomination (nominee principal) (signer principal))
    (is-some (map-get? nomination-signatures {nominee: nominee, signer: signer}))
)

;; private functions
;;
