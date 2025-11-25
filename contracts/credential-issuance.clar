;; Achievement Badge Protocol
;; Merit-based credential issuance system

(define-trait credential-trait
  (
    (transfer (uint principal principal (optional (buff 34))) (response bool uint))
    (get-name () (response (string-ascii 32) uint))
    (get-symbol () (response (string-ascii 10) uint))
    (get-decimals () (response uint uint))
    (get-balance (principal) (response uint uint))
    (get-total-supply () (response uint uint))
    (get-token-uri () (response (optional (string-utf8 256)) uint))
  )
)

(define-constant SYSTEM_ADMIN tx-sender)
(define-constant ERR_ACCESS_DENIED (err u500))
(define-constant ERR_NO_BALANCE (err u501))
(define-constant ERR_ZERO_INPUT (err u502))
(define-constant ERR_SYSTEM_LOCKED (err u503))
(define-constant ERR_ISSUER_ACTIVE (err u504))
(define-constant ERR_ISSUER_INACTIVE (err u505))
(define-constant ERR_INVALID_USER (err u506))
(define-constant ERR_BADGE_CLAIMED (err u507))

(define-fungible-token merit-points u1000000000000)

(define-data-var system-name (string-ascii 32) "MeritBadge")
(define-data-var system-code (string-ascii 10) "BADGE")
(define-data-var point-precision uint u6)
(define-data-var badge-metadata (optional (string-utf8 256)) none)
(define-data-var issuance-active bool true)

(define-map authorized-issuers principal bool)
(define-map badge-claims 
  { claim-id: (buff 32), badge-tier: uint }
  { 
    claimant: principal,
    evidence-hash: (buff 64),
    points-awarded: uint,
    claim-block: uint,
    verified: bool
  }
)

(define-map verification-records
  { verification-id: (buff 32), badge-tier: uint }
  {
    awardee: principal,
    points-given: uint,
    verify-block: uint,
    approved: bool
  }
)

(define-data-var claim-counter uint u0)

(define-private (validate-user (addr principal))
  (not (is-eq addr (as-contract tx-sender)))
)

(define-read-only (get-name)
  (ok (var-get system-name))
)

(define-read-only (get-symbol)
  (ok (var-get system-code))
)

(define-read-only (get-decimals)
  (ok (var-get point-precision))
)

(define-read-only (get-balance (user principal))
  (ok (ft-get-balance merit-points user))
)

(define-read-only (get-total-supply)
  (ok (ft-get-supply merit-points))
)

(define-read-only (get-token-uri)
  (ok (var-get badge-metadata))
)

(define-read-only (check-issuer-status (issuer principal))
  (default-to false (map-get? authorized-issuers issuer))
)

(define-read-only (check-system-status)
  (ok (var-get issuance-active))
)

(define-read-only (get-badge-claim (claim-id (buff 32)) (badge-tier uint))
  (map-get? badge-claims { claim-id: claim-id, badge-tier: badge-tier })
)

(define-read-only (get-verification (verification-id (buff 32)) (badge-tier uint))
  (map-get? verification-records { verification-id: verification-id, badge-tier: badge-tier })
)

(define-public (transfer (points uint) (sender principal) (recipient principal) (note (optional (buff 34))))
  (begin
    (asserts! (or (is-eq tx-sender sender) (is-eq contract-caller sender)) ERR_ACCESS_DENIED)
    (asserts! (> points u0) ERR_ZERO_INPUT)
    (asserts! (validate-user recipient) ERR_INVALID_USER)
    (try! (ft-transfer? merit-points points sender recipient))
    (match note data (print data) 0x)
    (ok true)
  )
)

(define-public (award-points (points uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender SYSTEM_ADMIN) ERR_ACCESS_DENIED)
    (asserts! (> points u0) ERR_ZERO_INPUT)
    (asserts! (validate-user recipient) ERR_INVALID_USER)
    (ft-mint? merit-points points recipient)
  )
)

(define-public (revoke-points (points uint) (user principal))
  (begin
    (asserts! (or (is-eq tx-sender user) (is-eq tx-sender SYSTEM_ADMIN)) ERR_ACCESS_DENIED)
    (asserts! (> points u0) ERR_ZERO_INPUT)
    (ft-burn? merit-points points user)
  )
)

(define-public (add-issuer (issuer principal))
  (begin
    (asserts! (is-eq tx-sender SYSTEM_ADMIN) ERR_ACCESS_DENIED)
    (asserts! (validate-user issuer) ERR_INVALID_USER)
    (ok (map-set authorized-issuers issuer true))
  )
)

(define-public (revoke-issuer (issuer principal))
  (begin
    (asserts! (is-eq tx-sender SYSTEM_ADMIN) ERR_ACCESS_DENIED)
    (asserts! (validate-user issuer) ERR_INVALID_USER)
    (ok (map-set authorized-issuers issuer false))
  )
)

(define-public (pause-system)
  (begin
    (asserts! (is-eq tx-sender SYSTEM_ADMIN) ERR_ACCESS_DENIED)
    (ok (var-set issuance-active (not (var-get issuance-active))))
  )
)

(define-public (submit-claim (points uint) (badge-tier uint) (evidence (buff 64)))
  (let
    (
      (counter (var-get claim-counter))
      (claim-hash (sha256 (concat 
                     (concat (unwrap-panic (to-consensus-buff? tx-sender)) 
                             (unwrap-panic (to-consensus-buff? points))) 
                     (unwrap-panic (to-consensus-buff? counter)))))
    )
    (asserts! (var-get issuance-active) ERR_SYSTEM_LOCKED)
    (asserts! (> points u0) ERR_ZERO_INPUT)
    (asserts! (> badge-tier u0) ERR_ZERO_INPUT)
    (asserts! (> (len evidence) u0) ERR_INVALID_USER)
    (asserts! (is-none (map-get? badge-claims { claim-id: claim-hash, badge-tier: badge-tier })) ERR_BADGE_CLAIMED)
    
    (try! (ft-burn? merit-points points tx-sender))
    
    (map-set badge-claims
      { claim-id: claim-hash, badge-tier: badge-tier }
      {
        claimant: tx-sender,
        evidence-hash: evidence,
        points-awarded: points,
        claim-block: block-height,
        verified: true
      }
    )
    
    (var-set claim-counter (+ counter u1))
    
    (print {
      action: "badge-claimed",
      claim-hash: claim-hash,
      claimant: tx-sender,
      evidence: evidence,
      points: points,
      tier: badge-tier
    })
    
    (ok claim-hash)
  )
)

(define-public (verify-badge (points uint) (awardee principal) (badge-tier uint) (proof (buff 32)))
  (begin
    (asserts! (var-get issuance-active) ERR_SYSTEM_LOCKED)
    (asserts! (check-issuer-status tx-sender) ERR_ACCESS_DENIED)
    (asserts! (> points u0) ERR_ZERO_INPUT)
    (asserts! (validate-user awardee) ERR_INVALID_USER)
    (asserts! (> badge-tier u0) ERR_ZERO_INPUT)
    (asserts! (> (len proof) u0) ERR_ZERO_INPUT)
    (asserts! (is-none (map-get? verification-records { verification-id: proof, badge-tier: badge-tier })) ERR_BADGE_CLAIMED)
    
    (try! (ft-mint? merit-points points awardee))
    
    (map-set verification-records
      { verification-id: proof, badge-tier: badge-tier }
      {
        awardee: awardee,
        points-given: points,
        verify-block: block-height,
        approved: true
      }
    )
    
    (print {
      action: "badge-verified",
      verification-id: proof,
      awardee: awardee,
      points: points,
      tier: badge-tier
    })
    
    (ok true)
  )
)

(define-public (set-metadata (new-uri (optional (string-utf8 256))))
  (begin
    (asserts! (is-eq tx-sender SYSTEM_ADMIN) ERR_ACCESS_DENIED)
    (match new-uri
      uri (var-set badge-metadata (some uri))
      (var-set badge-metadata none)
    )
    (ok true)
  )
)

(begin
  (try! (ft-mint? merit-points u500000000000 SYSTEM_ADMIN))
)