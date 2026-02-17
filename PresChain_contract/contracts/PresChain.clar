;; title: PresChain
;; version: 1.0.0
;; summary: Presidential election protocol with multi-sig verification
;; description: A decentralized voting system for presidential elections featuring
;;              multi-signature verification and publicly auditable vote aggregation

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ELECTION-NOT-FOUND (err u101))
(define-constant ERR-ELECTION-CLOSED (err u102))
(define-constant ERR-ELECTION-ACTIVE (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-INVALID-CANDIDATE (err u105))
(define-constant ERR-NOT-VERIFIED (err u106))
(define-constant ERR-ALREADY-VERIFIED (err u107))
(define-constant ERR-INSUFFICIENT-SIGNATURES (err u108))
(define-constant ERR-INVALID-VERIFIER (err u109))

(define-constant REQUIRED-SIGNATURES u3)

;; data vars
(define-data-var election-counter uint u0)

;; data maps
;; Election tracking
(define-map elections
    uint
    {
        name: (string-ascii 100),
        start-height: uint,
        end-height: uint,
        is-active: bool,
        total-votes: uint,
        required-verifiers: uint
    }
)

;; Candidate registration per election
(define-map candidates
    { election-id: uint, candidate-id: uint }
    {
        name: (string-ascii 100),
        vote-count: uint,
        is-active: bool
    }
)

;; Track candidate count per election
(define-map election-candidate-count
    uint
    uint
)

;; Voter records - track who has voted
(define-map voter-records
    { election-id: uint, voter: principal }
    {
        has-voted: bool,
        candidate-id: uint,
        block-height: uint,
        verification-count: uint,
        is-verified: bool
    }
)

;; Authorized verifiers (election officials)
(define-map authorized-verifiers
    { election-id: uint, verifier: principal }
    bool
)

;; Vote verification signatures
(define-map vote-verifications
    { election-id: uint, voter: principal, verifier: principal }
    {
        verified: bool,
        verification-height: uint
    }
)

;; Election administrators
(define-map election-admins
    { election-id: uint, admin: principal }
    bool
)

;; public functions

;; Create a new election
(define-public (create-election (name (string-ascii 100)) (start-height uint) (end-height uint) (required-verifiers uint))
    (let
        (
            (election-id (+ (var-get election-counter) u1))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> end-height start-height) ERR-NOT-AUTHORIZED)

        (map-set elections election-id {
            name: name,
            start-height: start-height,
            end-height: end-height,
            is-active: true,
            total-votes: u0,
            required-verifiers: required-verifiers
        })

        (map-set election-admins { election-id: election-id, admin: CONTRACT-OWNER } true)
        (map-set election-candidate-count election-id u0)
        (var-set election-counter election-id)
        (ok election-id)
    )
)

;; Add a candidate to an election
(define-public (add-candidate (election-id uint) (candidate-name (string-ascii 100)))
    (let
        (
            (election (unwrap! (map-get? elections election-id) ERR-ELECTION-NOT-FOUND))
            (current-count (default-to u0 (map-get? election-candidate-count election-id)))
            (new-candidate-id (+ current-count u1))
        )
        (asserts! (is-election-admin election-id tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (< stacks-block-height (get start-height election)) ERR-ELECTION-ACTIVE)

        (map-set candidates
            { election-id: election-id, candidate-id: new-candidate-id }
            {
                name: candidate-name,
                vote-count: u0,
                is-active: true
            }
        )
        (map-set election-candidate-count election-id new-candidate-id)
        (ok new-candidate-id)
    )
)

;; Add authorized verifier for an election
(define-public (add-verifier (election-id uint) (verifier principal))
    (begin
        (asserts! (is-election-admin election-id tx-sender) ERR-NOT-AUTHORIZED)
        (map-set authorized-verifiers { election-id: election-id, verifier: verifier } true)
        (ok true)
    )
)

;; Cast a vote
(define-public (cast-vote (election-id uint) (candidate-id uint))
    (let
        (
            (election (unwrap! (map-get? elections election-id) ERR-ELECTION-NOT-FOUND))
            (candidate (unwrap! (map-get? candidates { election-id: election-id, candidate-id: candidate-id }) ERR-INVALID-CANDIDATE))
            (existing-vote (map-get? voter-records { election-id: election-id, voter: tx-sender }))
        )
        (asserts! (get is-active election) ERR-ELECTION-CLOSED)
        (asserts! (>= stacks-block-height (get start-height election)) ERR-ELECTION-CLOSED)
        (asserts! (< stacks-block-height (get end-height election)) ERR-ELECTION-CLOSED)
        (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)
        (asserts! (get is-active candidate) ERR-INVALID-CANDIDATE)

        ;; Record the vote
        (map-set voter-records
            { election-id: election-id, voter: tx-sender }
            {
                has-voted: true,
                candidate-id: candidate-id,
                block-height: stacks-block-height,
                verification-count: u0,
                is-verified: false
            }
        )

        (ok true)
    )
)

;; Verify a vote (multi-sig verification)
(define-public (verify-vote (election-id uint) (voter principal))
    (let
        (
            (vote-record (unwrap! (map-get? voter-records { election-id: election-id, voter: voter }) ERR-NOT-AUTHORIZED))
            (existing-verification (map-get? vote-verifications { election-id: election-id, voter: voter, verifier: tx-sender }))
            (current-verifications (get verification-count vote-record))
            (election (unwrap! (map-get? elections election-id) ERR-ELECTION-NOT-FOUND))
            (candidate-id (get candidate-id vote-record))
            (candidate (unwrap! (map-get? candidates { election-id: election-id, candidate-id: candidate-id }) ERR-INVALID-CANDIDATE))
        )
        (asserts! (is-authorized-verifier election-id tx-sender) ERR-INVALID-VERIFIER)
        (asserts! (is-none existing-verification) ERR-ALREADY-VERIFIED)
        (asserts! (get has-voted vote-record) ERR-NOT-AUTHORIZED)

        ;; Record verification
        (map-set vote-verifications
            { election-id: election-id, voter: voter, verifier: tx-sender }
            {
                verified: true,
                verification-height: stacks-block-height
            }
        )

        (let
            (
                (new-verification-count (+ current-verifications u1))
            )
            ;; Update vote record with new verification count
            (map-set voter-records
                { election-id: election-id, voter: voter }
                (merge vote-record { verification-count: new-verification-count })
            )

            ;; If threshold met, finalize the vote
            (if (>= new-verification-count REQUIRED-SIGNATURES)
                (begin
                    ;; Mark vote as verified
                    (map-set voter-records
                        { election-id: election-id, voter: voter }
                        (merge vote-record {
                            verification-count: new-verification-count,
                            is-verified: true
                        })
                    )

                    ;; Increment candidate vote count
                    (map-set candidates
                        { election-id: election-id, candidate-id: candidate-id }
                        (merge candidate {
                            vote-count: (+ (get vote-count candidate) u1)
                        })
                    )

                    ;; Increment total votes
                    (map-set elections election-id
                        (merge election {
                            total-votes: (+ (get total-votes election) u1)
                        })
                    )
                    (ok true)
                )
                (ok true)
            )
        )
    )
)

;; Close an election
(define-public (close-election (election-id uint))
    (let
        (
            (election (unwrap! (map-get? elections election-id) ERR-ELECTION-NOT-FOUND))
        )
        (asserts! (is-election-admin election-id tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (get is-active election) ERR-ELECTION-CLOSED)

        (map-set elections election-id
            (merge election { is-active: false })
        )
        (ok true)
    )
)

;; read only functions

;; Get election details
(define-read-only (get-election (election-id uint))
    (ok (map-get? elections election-id))
)

;; Get candidate details
(define-read-only (get-candidate (election-id uint) (candidate-id uint))
    (ok (map-get? candidates { election-id: election-id, candidate-id: candidate-id }))
)

;; Get vote record
(define-read-only (get-vote-record (election-id uint) (voter principal))
    (ok (map-get? voter-records { election-id: election-id, voter: voter }))
)

;; Check if vote is verified
(define-read-only (is-vote-verified (election-id uint) (voter principal))
    (ok (get is-verified
            (default-to
                { has-voted: false, candidate-id: u0, block-height: u0, verification-count: u0, is-verified: false }
                (map-get? voter-records { election-id: election-id, voter: voter })
            )
        )
    )
)

;; Get total candidate count for election
(define-read-only (get-candidate-count (election-id uint))
    (ok (default-to u0 (map-get? election-candidate-count election-id)))
)

;; Get verification status
(define-read-only (get-verification-status (election-id uint) (voter principal) (verifier principal))
    (ok (map-get? vote-verifications { election-id: election-id, voter: voter, verifier: verifier }))
)

;; Check if user is authorized verifier
(define-read-only (is-authorized-verifier (election-id uint) (verifier principal))
    (default-to false (map-get? authorized-verifiers { election-id: election-id, verifier: verifier }))
)

;; Check if user is election admin
(define-read-only (is-election-admin (election-id uint) (admin principal))
    (default-to false (map-get? election-admins { election-id: election-id, admin: admin }))
)

;; Get current election counter
(define-read-only (get-election-counter)
    (ok (var-get election-counter))
)

;; Get election results summary
(define-read-only (get-election-results (election-id uint))
    (let
        (
            (election (unwrap! (map-get? elections election-id) ERR-ELECTION-NOT-FOUND))
        )
        (ok {
            election-name: (get name election),
            is-active: (get is-active election),
            total-verified-votes: (get total-votes election),
            start-height: (get start-height election),
            end-height: (get end-height election)
        })
    )
)
