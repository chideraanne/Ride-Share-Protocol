;; Eco-Ride Token Network Smart Contract
;; A blockchain-based carpooling platform that incentivizes shared transportation through tokenized rewards.
;; Users earn tokens for participating in carpools, reducing carbon emissions and traffic congestion.

;; Error constants
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INSUFFICIENT-TOKEN-BALANCE (err u101))
(define-constant ERR-JOURNEY-NOT-FOUND (err u102))
(define-constant ERR-JOURNEY-ALREADY-FINISHED (err u103))
(define-constant ERR-JOURNEY-ALREADY-CANCELED (err u104))
(define-constant ERR-INVALID-USER-ADDRESS (err u105))
(define-constant ERR-PASSENGER-LIMIT-REACHED (err u106))
(define-constant ERR-JOURNEY-NOT-AVAILABLE (err u107))
(define-constant ERR-INVALID-AMOUNT-PROVIDED (err u108))
(define-constant ERR-USER-NOT-IN-SYSTEM (err u109))
(define-constant ERR-USER-ALREADY-IN-SYSTEM (err u110))
(define-constant ERR-INVALID-LOCATION-DATA (err u111))
(define-constant ERR-ALREADY-PASSENGER-IN-JOURNEY (err u112))
(define-constant ERR-DRIVER-CANNOT-JOIN-OWN-JOURNEY (err u113))
(define-constant ERR-JOURNEY-NOT-INITIATED (err u114))
(define-constant ERR-CONFIRMATION-PERIOD-EXPIRED (err u115))

;; Core contract configuration
(define-constant contract-administrator tx-sender)
(define-constant reward-token-name "CarpoolReward")
(define-constant reward-token-symbol "CPR")
(define-constant token-decimal-places u6)
(define-constant standard-journey-reward u1000000)
(define-constant driver-reward-multiplier u2)
(define-constant reward-per-kilometer u100)
(define-constant validation-time-window u144)

;; Geographic coordinate boundaries
(define-constant minimum-latitude-value -90000000)
(define-constant maximum-latitude-value 90000000)
(define-constant minimum-longitude-value -180000000)
(define-constant maximum-longitude-value 180000000)

;; Token system limits
(define-constant maximum-transferable-tokens u1000000000000)

;; Global state management
(define-data-var current-token-supply uint u0)
(define-data-var journey-identifier-counter uint u1)
(define-data-var platform-token-reserve uint u0)

;; User account profiles
(define-map user-accounts principal {
    is-active-member: bool,
    community-reputation: uint,
    completed-journey-count: uint,
    cumulative-distance-kilometers: uint,
    environmental-credits-accumulated: uint
})

;; User token holdings
(define-map account-token-holdings principal uint)

;; Carpool journey records
(define-map carpool-journeys uint {
    journey-organizer: principal,
    starting-point-latitude: int,
    starting-point-longitude: int,
    ending-point-latitude: int,
    ending-point-longitude: int,
    scheduled-departure-block: uint,
    maximum-rider-capacity: uint,
    current-rider-count: uint,
    token-reward-per-rider: uint,
    journey-state: (string-ascii 20),
    estimated-distance-kilometers: uint,
    journey-creation-block: uint
})

;; Journey membership tracking
(define-map journey-membership-records { journey-identifier: uint, member-address: principal } {
    enrollment-block-height: uint,
    participation-confirmed: bool,
    journey-completion-status: bool
})

;; Journey completion verification
(define-map journey-completion-records uint {
    completion-block-height: uint,
    verifying-party: principal,
    actual-distance-traveled: uint,
    verified-participants-list: (list 10 principal)
})

;; Validates geographic coordinates within acceptable ranges
(define-private (validate-geographic-coordinates (latitude-value int) (longitude-value int))
    (and 
        (>= latitude-value minimum-latitude-value)
        (<= latitude-value maximum-latitude-value)
        (>= longitude-value minimum-longitude-value)
        (<= longitude-value maximum-longitude-value)
    )
)

;; Ensures token amount is within valid operational bounds
(define-private (validate-token-transaction-amount (token-quantity uint))
    (and (> token-quantity u0) (<= token-quantity maximum-transferable-tokens))
)

;; Verifies principal address is not the zero address
(define-private (validate-user-principal (user-principal principal))
    (not (is-eq user-principal 'SP000000000000000000002Q6VF78))
)

;; Creates a new user account in the platform
(define-public (create-user-account)
    (let ((requesting-user tx-sender))
        (if (is-some (map-get? user-accounts requesting-user))
            ERR-USER-ALREADY-IN-SYSTEM
            (begin
                (map-set user-accounts requesting-user {
                    is-active-member: true,
                    community-reputation: u100,
                    completed-journey-count: u0,
                    cumulative-distance-kilometers: u0,
                    environmental-credits-accumulated: u0
                })
                (ok true)
            )
        )
    )
)

;; Organizes a new carpool journey with specified route and capacity
(define-public (organize-carpool-journey (start-lat int) (start-lng int) (end-lat int) (end-lng int) 
                           (departure-block uint) (rider-capacity uint) (trip-distance-km uint))
    (let ((journey-organizer tx-sender)
          (new-journey-id (var-get journey-identifier-counter)))
        (asserts! (check-user-registration journey-organizer) ERR-USER-NOT-IN-SYSTEM)
        (asserts! (> rider-capacity u0) ERR-INVALID-AMOUNT-PROVIDED)
        (asserts! (> trip-distance-km u0) ERR-INVALID-LOCATION-DATA)
        (asserts! (> departure-block block-height) ERR-INVALID-AMOUNT-PROVIDED)
        
        (asserts! (validate-geographic-coordinates start-lat start-lng) ERR-INVALID-LOCATION-DATA)
        (asserts! (validate-geographic-coordinates end-lat end-lng) ERR-INVALID-LOCATION-DATA)
        
        (map-set carpool-journeys new-journey-id {
            journey-organizer: journey-organizer,
            starting-point-latitude: start-lat,
            starting-point-longitude: start-lng,
            ending-point-latitude: end-lat,
            ending-point-longitude: end-lng,
            scheduled-departure-block: departure-block,
            maximum-rider-capacity: rider-capacity,
            current-rider-count: u0,
            token-reward-per-rider: (* trip-distance-km reward-per-kilometer),
            journey-state: "active",
            estimated-distance-kilometers: trip-distance-km,
            journey-creation-block: block-height
        })
        
        (var-set journey-identifier-counter (+ new-journey-id u1))
        (ok new-journey-id)
    )
)

;; Enrolls a passenger in an available carpool journey
(define-public (enroll-as-passenger (journey-id uint))
    (let ((enrolling-user tx-sender)
          (journey-information (unwrap! (map-get? carpool-journeys journey-id) ERR-JOURNEY-NOT-FOUND)))
        
        (asserts! (check-user-registration enrolling-user) ERR-USER-NOT-IN-SYSTEM)
        (asserts! (not (is-eq enrolling-user (get journey-organizer journey-information))) ERR-DRIVER-CANNOT-JOIN-OWN-JOURNEY)
        (asserts! (is-eq (get journey-state journey-information) "active") ERR-JOURNEY-NOT-AVAILABLE)
        (asserts! (< (get current-rider-count journey-information) (get maximum-rider-capacity journey-information)) ERR-PASSENGER-LIMIT-REACHED)
        (asserts! (is-none (map-get? journey-membership-records { journey-identifier: journey-id, member-address: enrolling-user })) ERR-ALREADY-PASSENGER-IN-JOURNEY)
        
        (map-set journey-membership-records { journey-identifier: journey-id, member-address: enrolling-user } {
            enrollment-block-height: block-height,
            participation-confirmed: false,
            journey-completion-status: false
        })
        
        (map-set carpool-journeys journey-id 
            (merge journey-information { current-rider-count: (+ (get current-rider-count journey-information) u1) }))
        
        (ok true)
    )
)

;; Finalizes and validates a completed carpool journey
(define-public (finalize-carpool-journey (journey-id uint) (verified-distance uint))
    (let ((finalizing-user tx-sender)
          (journey-information (unwrap! (map-get? carpool-journeys journey-id) ERR-JOURNEY-NOT-FOUND)))
        
        (asserts! (is-eq finalizing-user (get journey-organizer journey-information)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get journey-state journey-information) "active") ERR-JOURNEY-ALREADY-FINISHED)
        (asserts! (> verified-distance u0) ERR-INVALID-AMOUNT-PROVIDED)
        
        (map-set carpool-journeys journey-id 
            (merge journey-information { journey-state: "completed" }))
        
        (map-set journey-completion-records journey-id {
            completion-block-height: block-height,
            verifying-party: finalizing-user,
            actual-distance-traveled: verified-distance,
            verified-participants-list: (list)
        })
        
        (try! (allocate-journey-rewards journey-id verified-distance))
        (ok true)
    )
)

;; Cancels a scheduled journey before departure
(define-public (cancel-scheduled-journey (journey-id uint))
    (let ((canceling-user tx-sender)
          (journey-information (unwrap! (map-get? carpool-journeys journey-id) ERR-JOURNEY-NOT-FOUND)))
        
        (asserts! (is-eq canceling-user (get journey-organizer journey-information)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get journey-state journey-information) "active") ERR-JOURNEY-ALREADY-FINISHED)
        
        (map-set carpool-journeys journey-id 
            (merge journey-information { journey-state: "cancelled" }))
        
        (ok true)
    )
)

;; Issues new tokens to specified recipient (admin only)
(define-public (issue-platform-tokens (recipient-address principal) (token-amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-token-transaction-amount token-amount) ERR-INVALID-AMOUNT-PROVIDED)
        (asserts! (validate-user-principal recipient-address) ERR-INVALID-USER-ADDRESS)
        
        (let ((recipient-current-balance (default-to u0 (map-get? account-token-holdings recipient-address))))
            (map-set account-token-holdings recipient-address (+ recipient-current-balance token-amount))
            (var-set current-token-supply (+ (var-get current-token-supply) token-amount))
            (ok true)
        )
    )
)

;; Transfers tokens between user accounts
(define-public (execute-token-transfer (receiving-address principal) (transfer-amount uint))
    (let ((sender-current-balance (default-to u0 (map-get? account-token-holdings tx-sender))))
        (asserts! (>= sender-current-balance transfer-amount) ERR-INSUFFICIENT-TOKEN-BALANCE)
        (asserts! (validate-token-transaction-amount transfer-amount) ERR-INVALID-AMOUNT-PROVIDED)
        (asserts! (validate-user-principal receiving-address) ERR-INVALID-USER-ADDRESS)
        
        (let ((receiver-current-balance (default-to u0 (map-get? account-token-holdings receiving-address))))
            (map-set account-token-holdings tx-sender (- sender-current-balance transfer-amount))
            (map-set account-token-holdings receiving-address (+ receiver-current-balance transfer-amount))
            (ok true)
        )
    )
)

;; Distributes reward tokens to journey participants upon completion
(define-private (allocate-journey-rewards (journey-id uint) (distance-traveled uint))
    (let ((journey-information (unwrap! (map-get? carpool-journeys journey-id) ERR-JOURNEY-NOT-FOUND))
          (journey-driver (get journey-organizer journey-information))
          (total-passengers (get current-rider-count journey-information)))
        
        (let ((driver-total-reward (* distance-traveled reward-per-kilometer driver-reward-multiplier))
              (passenger-standard-reward (* distance-traveled reward-per-kilometer)))
            
            (let ((driver-existing-balance (default-to u0 (map-get? account-token-holdings journey-driver))))
                (map-set account-token-holdings journey-driver (+ driver-existing-balance driver-total-reward))
                (var-set current-token-supply (+ (var-get current-token-supply) driver-total-reward))
            )
            
            (match (map-get? user-accounts journey-driver)
                driver-profile (begin
                    (map-set user-accounts journey-driver 
                        (merge driver-profile {
                            completed-journey-count: (+ (get completed-journey-count driver-profile) u1),
                            cumulative-distance-kilometers: (+ (get cumulative-distance-kilometers driver-profile) distance-traveled),
                            community-reputation: (+ (get community-reputation driver-profile) u10)
                        }))
                    true)
                false
            )
            
            (ok true)
        )
    )
)

;; Verifies if a user has registered account
(define-private (check-user-registration (user-address principal))
    (match (map-get? user-accounts user-address)
        account-data (get is-active-member account-data)
        false
    )
)

;; Retrieves complete user profile information
(define-read-only (retrieve-user-profile (user-address principal))
    (map-get? user-accounts user-address)
)

;; Returns token balance for specified user
(define-read-only (query-token-balance (user-address principal))
    (default-to u0 (map-get? account-token-holdings user-address))
)

;; Fetches comprehensive journey details
(define-read-only (fetch-journey-information (journey-id uint))
    (map-get? carpool-journeys journey-id)
)

;; Checks if user is enrolled in specific journey
(define-read-only (verify-journey-membership (journey-id uint) (user-address principal))
    (is-some (map-get? journey-membership-records { journey-identifier: journey-id, member-address: user-address }))
)

;; Retrieves journey completion verification data
(define-read-only (get-completion-verification (journey-id uint))
    (map-get? journey-completion-records journey-id)
)

;; Returns overall platform statistics
(define-read-only (fetch-platform-statistics)
    {
        total-supply: (var-get current-token-supply),
        next-ride-id: (var-get journey-identifier-counter),
        contract-balance: (var-get platform-token-reserve)
    }
)

;; Provides token metadata and supply information
(define-read-only (get-token-metadata)
    {
        name: reward-token-name,
        symbol: reward-token-symbol,
        decimals: token-decimal-places,
        total-supply: (var-get current-token-supply)
    }
)