(define-non-fungible-token social-handle (string-ascii 64))

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-handle-exists (err u102))
(define-constant err-invalid-handle (err u103))
(define-constant err-handle-not-found (err u104))
(define-constant err-insufficient-payment (err u105))
(define-constant err-transfer-failed (err u106))

(define-constant err-handle-reserved (err u107))
(define-constant err-reservation-not-found (err u108))
(define-constant err-reservation-expired (err u109))
(define-constant reservation-period u144)
(define-data-var reservation-fee uint u100000)

(define-constant err-handle-expired (err u110))
(define-constant err-invalid-lease-period (err u111))

(define-constant err-badge-already-exists (err u112))
(define-constant err-badge-not-found (err u113))
(define-constant err-unauthorized-badge (err u114))

(define-constant badge-verified u1)
(define-constant badge-early-adopter u2)
(define-constant badge-premium u3)
(define-constant badge-veteran u4)

(define-data-var premium-badge-fee uint u5000000)

(define-data-var lease-fee-per-block uint u10)

(define-constant lease-1-month u4320)
(define-constant lease-3-months u12960)
(define-constant lease-6-months u25920)
(define-constant lease-12-months u51840)

(define-data-var next-token-id uint u1)
(define-data-var registration-fee uint u1000000)
(define-data-var min-handle-length uint u3)
(define-data-var max-handle-length uint u32)

(define-map handles-to-owners (string-ascii 64) principal)
(define-map owners-to-handles principal (string-ascii 64))
(define-map handle-metadata (string-ascii 64) {
    created-at: uint,
    last-updated: uint,
    profile-url: (optional (string-ascii 256))
})

(define-read-only (get-handle-owner (handle (string-ascii 64)))
    (map-get? handles-to-owners handle)
)

(define-read-only (get-owner-handle (owner principal))
    (map-get? owners-to-handles owner)
)

(define-read-only (get-handle-metadata (handle (string-ascii 64)))
    (map-get? handle-metadata handle)
)

(define-read-only (get-registration-fee)
    (var-get registration-fee)
)

(define-read-only (get-handle-length-limits)
    {
        min: (var-get min-handle-length),
        max: (var-get max-handle-length)
    }
)

(define-read-only (is-handle-available (handle (string-ascii 64)))
    (is-none (map-get? handles-to-owners handle))
)

(define-read-only (is-valid-handle (handle (string-ascii 64)))
    (let (
        (handle-len (len handle))
        (min-len (var-get min-handle-length))
        (max-len (var-get max-handle-length))
    )
        (and
            (>= handle-len min-len)
            (<= handle-len max-len)
            (is-handle-chars-valid handle)
        )
    )
)

(define-private (is-handle-chars-valid (handle (string-ascii 64)))
    true
)


(define-public (register-handle (handle (string-ascii 64)))
    (let (
        (token-id (var-get next-token-id))
        (fee (var-get registration-fee))
        (current-block stacks-block-height)
    )
        (asserts! (is-valid-handle handle) err-invalid-handle)
        (asserts! (is-handle-available handle) err-handle-exists)
        (asserts! (>= (stx-get-balance tx-sender) fee) err-insufficient-payment)
        
        (try! (stx-transfer? fee tx-sender contract-owner))
        (try! (nft-mint? social-handle handle tx-sender))
        
        (map-set handles-to-owners handle tx-sender)
        (map-set owners-to-handles tx-sender handle)
        (map-set handle-metadata handle {
            created-at: current-block,
            last-updated: current-block,
            profile-url: none
        })
        
        (var-set next-token-id (+ token-id u1))
        (ok token-id)
    )
)

(define-public (transfer-handle (handle (string-ascii 64)) (new-owner principal))
    (let (
        (current-owner (unwrap! (map-get? handles-to-owners handle) err-handle-not-found))
        (current-block stacks-block-height)
    )
        (asserts! (is-eq tx-sender current-owner) err-not-token-owner)
        
        (try! (nft-transfer? social-handle handle current-owner new-owner))
        
        (map-delete owners-to-handles current-owner)
        (map-set handles-to-owners handle new-owner)
        (map-set owners-to-handles new-owner handle)
        (map-set handle-metadata handle 
            (merge (unwrap-panic (map-get? handle-metadata handle))
                   { last-updated: current-block }
            )
        )
        
        (ok true)
    )
)

(define-public (update-profile-url (handle (string-ascii 64)) (profile-url (string-ascii 256)))
    (let (
        (owner (unwrap! (map-get? handles-to-owners handle) err-handle-not-found))
        (current-block stacks-block-height)
    )
        (asserts! (is-eq tx-sender owner) err-not-token-owner)
        
        (map-set handle-metadata handle
            (merge (unwrap-panic (map-get? handle-metadata handle))
                   { 
                       profile-url: (some profile-url),
                       last-updated: current-block
                   }
            )
        )
        
        (ok true)
    )
)

(define-public (burn-handle (handle (string-ascii 64)))
    (let (
        (owner (unwrap! (map-get? handles-to-owners handle) err-handle-not-found))
    )
        (asserts! (is-eq tx-sender owner) err-not-token-owner)
        
        (try! (nft-burn? social-handle handle owner))
        
        (map-delete handles-to-owners handle)
        (map-delete owners-to-handles owner)
        (map-delete handle-metadata handle)
        
        (ok true)
    )
)

(define-public (set-registration-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set registration-fee new-fee)
        (ok true)
    )
)

(define-public (set-handle-length-limits (new-min uint) (new-max uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (< new-min new-max) err-invalid-handle)
        (var-set min-handle-length new-min)
        (var-set max-handle-length new-max)
        (ok true)
    )
)



(define-map handle-reservations (string-ascii 64) {
    reserver: principal,
    reserved-at: uint,
    expires-at: uint
})

(define-read-only (get-reservation (handle (string-ascii 64)))
    (map-get? handle-reservations handle)
)

(define-read-only (is-reservation-active (handle (string-ascii 64)))
    (match (map-get? handle-reservations handle)
        reservation (> (get expires-at reservation) stacks-block-height)
        false
    )
)

(define-read-only (get-reservation-fee)
    (var-get reservation-fee)
)

(define-public (reserve-handle (handle (string-ascii 64)))
    (let (
        (current-block stacks-block-height)
        (expires-at (+ current-block reservation-period))
        (fee (var-get reservation-fee))
    )
        (asserts! (is-valid-handle handle) err-invalid-handle)
        (asserts! (is-handle-available handle) err-handle-exists)
        (asserts! (not (is-reservation-active handle)) err-handle-reserved)
        (asserts! (>= (stx-get-balance tx-sender) fee) err-insufficient-payment)
        
        (try! (stx-transfer? fee tx-sender contract-owner))
        
        (map-set handle-reservations handle {
            reserver: tx-sender,
            reserved-at: current-block,
            expires-at: expires-at
        })
        
        (ok expires-at)
    )
)

(define-public (register-reserved-handle (handle (string-ascii 64)))
    (let (
        (reservation (unwrap! (map-get? handle-reservations handle) err-reservation-not-found))
        (reserver (get reserver reservation))
        (expires-at (get expires-at reservation))
        (token-id (var-get next-token-id))
        (reg-fee (var-get registration-fee))
        (res-fee (var-get reservation-fee))
        (final-fee (- reg-fee res-fee))
        (current-block stacks-block-height)
    )
        (asserts! (is-eq tx-sender reserver) err-not-token-owner)
        (asserts! (> expires-at current-block) err-reservation-expired)
        (asserts! (>= (stx-get-balance tx-sender) final-fee) err-insufficient-payment)
        
        (try! (stx-transfer? final-fee tx-sender contract-owner))
        (try! (nft-mint? social-handle handle tx-sender))
        
        (map-delete handle-reservations handle)
        (map-set handles-to-owners handle tx-sender)
        (map-set owners-to-handles tx-sender handle)
        (map-set handle-metadata handle {
            created-at: current-block,
            last-updated: current-block,
            profile-url: none
        })
        
        (var-set next-token-id (+ token-id u1))
        (ok token-id)
    )
)

(define-public (cancel-reservation (handle (string-ascii 64)))
    (let (
        (reservation (unwrap! (map-get? handle-reservations handle) err-reservation-not-found))
        (reserver (get reserver reservation))
    )
        (asserts! (is-eq tx-sender reserver) err-not-token-owner)
        
        (map-delete handle-reservations handle)
        (ok true)
    )
)


(define-map handle-leases (string-ascii 64) {
    expires-at: uint,
    total-paid: uint
})

(define-read-only (get-handle-lease (handle (string-ascii 64)))
    (map-get? handle-leases handle)
)

(define-read-only (is-handle-expired (handle (string-ascii 64)))
    (match (map-get? handle-leases handle)
        lease-info (<= (get expires-at lease-info) stacks-block-height)
        false
    )
)

(define-read-only (calculate-lease-cost (blocks uint))
    (* blocks (var-get lease-fee-per-block))
)

(define-read-only (is-valid-lease-period (blocks uint))
    (or 
        (is-eq blocks lease-1-month)
        (or
            (is-eq blocks lease-3-months)
            (or
                (is-eq blocks lease-6-months)
                (is-eq blocks lease-12-months)
            )
        )
    )
)

(define-public (register-leased-handle (handle (string-ascii 64)) (lease-blocks uint))
    (let (
        (token-id (var-get next-token-id))
        (reg-fee (var-get registration-fee))
        (lease-cost (calculate-lease-cost lease-blocks))
        (total-fee (+ reg-fee lease-cost))
        (current-block stacks-block-height)
        (expires-at (+ current-block lease-blocks))
    )
        (asserts! (is-valid-handle handle) err-invalid-handle)
        (asserts! (is-valid-lease-period lease-blocks) err-invalid-lease-period)
        (asserts! (or (is-handle-available handle) (is-handle-expired handle)) err-handle-exists)
        (asserts! (>= (stx-get-balance tx-sender) total-fee) err-insufficient-payment)
        
        (try! (stx-transfer? total-fee tx-sender contract-owner))
        (try! (nft-mint? social-handle handle tx-sender))
        
        (map-set handles-to-owners handle tx-sender)
        (map-set owners-to-handles tx-sender handle)
        (map-set handle-metadata handle {
            created-at: current-block,
            last-updated: current-block,
            profile-url: none
        })
        (map-set handle-leases handle {
            expires-at: expires-at,
            total-paid: lease-cost
        })
        
        (var-set next-token-id (+ token-id u1))
        (ok {token-id: token-id, expires-at: expires-at})
    )
)

(define-map handle-badges 
    {handle: (string-ascii 64), badge-id: uint}
    {awarded-at: uint, awarded-by: principal}
)

(define-read-only (has-badge (handle (string-ascii 64)) (badge-id uint))
    (is-some (map-get? handle-badges {handle: handle, badge-id: badge-id}))
)

(define-read-only (get-badge-info (handle (string-ascii 64)) (badge-id uint))
    (map-get? handle-badges {handle: handle, badge-id: badge-id})
)

(define-read-only (get-premium-badge-fee)
    (var-get premium-badge-fee)
)

(define-read-only (is-veteran-eligible (handle (string-ascii 64)))
    (match (map-get? handle-metadata handle)
        metadata (>= (- stacks-block-height (get created-at metadata)) u52560)
        false
    )
)

(define-public (award-verified-badge (handle (string-ascii 64)))
    (let (
        (owner (unwrap! (map-get? handles-to-owners handle) err-handle-not-found))
        (current-block stacks-block-height)
    )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (has-badge handle badge-verified)) err-badge-already-exists)
        
        (map-set handle-badges 
            {handle: handle, badge-id: badge-verified}
            {awarded-at: current-block, awarded-by: contract-owner}
        )
        (ok true)
    )
)

(define-public (claim-premium-badge (handle (string-ascii 64)))
    (let (
        (owner (unwrap! (map-get? handles-to-owners handle) err-handle-not-found))
        (fee (var-get premium-badge-fee))
        (current-block stacks-block-height)
    )
        (asserts! (is-eq tx-sender owner) err-not-token-owner)
        (asserts! (not (has-badge handle badge-premium)) err-badge-already-exists)
        (asserts! (>= (stx-get-balance tx-sender) fee) err-insufficient-payment)
        
        (try! (stx-transfer? fee tx-sender contract-owner))
        (map-set handle-badges 
            {handle: handle, badge-id: badge-premium}
            {awarded-at: current-block, awarded-by: tx-sender}
        )
        (ok true)
    )
)

(define-public (claim-veteran-badge (handle (string-ascii 64)))
    (let (
        (owner (unwrap! (map-get? handles-to-owners handle) err-handle-not-found))
        (current-block stacks-block-height)
    )
        (asserts! (is-eq tx-sender owner) err-not-token-owner)
        (asserts! (not (has-badge handle badge-veteran)) err-badge-already-exists)
        (asserts! (is-veteran-eligible handle) err-unauthorized-badge)
        
        (map-set handle-badges 
            {handle: handle, badge-id: badge-veteran}
            {awarded-at: current-block, awarded-by: tx-sender}
        )
        (ok true)
    )
)