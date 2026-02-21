;; title: racing_pigeon_club_registry
;; version: 1.0.0
;; summary: Smart contract for Racing Pigeon Club Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var contract-owner principal tx-sender)
(define-data-var total-clubs uint u0)
(define-data-var total-pigeons uint u0)

(define-map clubs
  { club-id: uint }
  {
    name: (string-ascii 100),
    owner: principal,
    location: (string-ascii 100),
    created-at: uint,
    member-count: uint
  }
)

(define-map pigeons
  { pigeon-id: uint }
  {
    name: (string-ascii 50),
    club-id: uint,
    owner: principal,
    breed: (string-ascii 50),
    registered-at: uint,
    wins: uint
  }
)

(define-map club-members
  { club-id: uint, member: principal }
  { joined-at: uint, is-active: bool }
)

(define-read-only (get-club-info (club-id uint))
  (map-get? clubs { club-id: club-id })
)

(define-read-only (get-pigeon-info (pigeon-id uint))
  (map-get? pigeons { pigeon-id: pigeon-id })
)

(define-read-only (get-club-stats)
  {
    total-clubs: (var-get total-clubs),
    total-pigeons: (var-get total-pigeons)
  }
)

(define-public (register-club (name (string-ascii 100)) (location (string-ascii 100)))
  (let
    (
      (new-club-id (+ (var-get total-clubs) u1))
    )
    (map-set clubs
      { club-id: new-club-id }
      {
        name: name,
        owner: tx-sender,
        location: location,
        created-at: burn-block-height,
        member-count: u0
      }
    )
    (var-set total-clubs new-club-id)
    (ok new-club-id)
  )
)

(define-public (register-pigeon (pigeon-name (string-ascii 50)) (club-id uint) (breed (string-ascii 50)))
  (let
    (
      (club (map-get? clubs { club-id: club-id }))
      (new-pigeon-id (+ (var-get total-pigeons) u1))
    )
    (if (is-some club)
      (begin
        (map-set pigeons
          { pigeon-id: new-pigeon-id }
          {
            name: pigeon-name,
            club-id: club-id,
            owner: tx-sender,
            breed: breed,
            registered-at: burn-block-height,
            wins: u0
          }
        )
        (var-set total-pigeons new-pigeon-id)
        (ok new-pigeon-id)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (join-club (club-id uint))
  (let
    (
      (club (map-get? clubs { club-id: club-id }))
    )
    (if (is-some club)
      (begin
        (map-set club-members
          { club-id: club-id, member: tx-sender }
          { joined-at: burn-block-height, is-active: true }
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (record-pigeon-win (pigeon-id uint))
  (let
    (
      (pigeon (map-get? pigeons { pigeon-id: pigeon-id }))
    )
    (if (is-some pigeon)
      (let
        (
          (pigeon-data (unwrap-panic pigeon))
        )
        (if (is-eq (get owner pigeon-data) tx-sender)
          (begin
            (map-set pigeons
              { pigeon-id: pigeon-id }
              (merge pigeon-data { wins: (+ (get wins pigeon-data) u1) })
            )
            (ok true)
          )
          (err ERR-UNAUTHORIZED)
        )
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (leave-club (club-id uint))
  (let
    (
      (membership (map-get? club-members { club-id: club-id, member: tx-sender }))
    )
    (if (is-some membership)
      (begin
        (map-set club-members
          { club-id: club-id, member: tx-sender }
          { joined-at: (get joined-at (unwrap-panic membership)), is-active: false }
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)
