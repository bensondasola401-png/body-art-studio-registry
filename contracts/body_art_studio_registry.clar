;; title: body_art_studio_registry
;; version: 1.0.0
;; summary: Smart contract for Body Art Studio Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var studio-counter uint u0)

(define-map studios
  { studio-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    location: (string-ascii 200),
    license-number: (string-ascii 50),
    rating: uint,
    created-at: uint,
    is-active: bool
  }
)

(define-map studio-artists
  { studio-id: uint, artist-id: uint }
  {
    artist-name: (string-ascii 100),
    specialty: (string-ascii 100),
    certification: bool,
    joined-at: uint
  }
)

(define-map studio-reviews
  { review-id: uint }
  {
    studio-id: uint,
    reviewer: principal,
    rating: uint,
    comment: (string-ascii 500),
    created-at: uint
  }
)

(define-data-var review-counter uint u0)

(define-read-only (get-studio (studio-id uint))
  (ok (map-get? studios { studio-id: studio-id }))
)

(define-read-only (get-studio-artist (studio-id uint) (artist-id uint))
  (ok (map-get? studio-artists { studio-id: studio-id, artist-id: artist-id }))
)

(define-read-only (get-total-studios)
  (ok (var-get studio-counter))
)

(define-public (register-studio (name (string-ascii 100)) (location (string-ascii 200)) (license-number (string-ascii 50)))
  (let ((new-id (+ (var-get studio-counter) u1)))
    (begin
      (map-set studios
        { studio-id: new-id }
        {
          owner: tx-sender,
          name: name,
          location: location,
          license-number: license-number,
          rating: u0,
          created-at: burn-block-height,
          is-active: true
        }
      )
      (var-set studio-counter new-id)
      (ok new-id)
    )
  )
)

(define-public (add-artist (studio-id uint) (artist-id uint) (artist-name (string-ascii 100)) (specialty (string-ascii 100)) (certification bool))
  (let ((studio (map-get? studios { studio-id: studio-id })))
    (if (is-some studio)
      (if (is-eq tx-sender (get owner (unwrap! studio (err ERR-NOT-FOUND))))
        (ok (map-set studio-artists
          { studio-id: studio-id, artist-id: artist-id }
          {
            artist-name: artist-name,
            specialty: specialty,
            certification: certification,
            joined-at: burn-block-height
          }
        ))
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (submit-review (studio-id uint) (rating uint) (comment (string-ascii 500)))
  (if (and (>= rating u1) (<= rating u5))
    (let ((review-id (+ (var-get review-counter) u1)))
      (begin
        (map-set studio-reviews
          { review-id: review-id }
          {
            studio-id: studio-id,
            reviewer: tx-sender,
            rating: rating,
            comment: comment,
            created-at: burn-block-height
          }
        )
        (var-set review-counter review-id)
        (ok review-id)
      )
    )
    (err ERR-INVALID-INPUT)
  )
)

(define-public (update-studio-status (studio-id uint) (is-active bool))
  (let ((studio (map-get? studios { studio-id: studio-id })))
    (if (is-some studio)
      (if (is-eq tx-sender (get owner (unwrap! studio (err ERR-NOT-FOUND))))
        (ok (map-set studios
          { studio-id: studio-id }
          (merge (unwrap! studio (err ERR-NOT-FOUND)) { is-active: is-active })
        ))
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (update-studio-rating (studio-id uint) (new-rating uint))
  (if (<= new-rating u100)
    (let ((studio (map-get? studios { studio-id: studio-id })))
      (if (is-some studio)
        (ok (map-set studios
          { studio-id: studio-id }
          (merge (unwrap! studio (err ERR-NOT-FOUND)) { rating: new-rating })
        ))
        (err ERR-NOT-FOUND)
      )
    )
    (err ERR-INVALID-INPUT)
  )
)
