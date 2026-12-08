import Foundation

/// Capability gate only. Does not grant a CarPlay entitlement or stream video.
enum CarPlayVideoReadiness {
    enum Status: Equatable {
        case unavailable
        case pendingVerification
        case eligible
    }

    struct Requirements {
        let appleEntitlementApproved: Bool
        let vehicleSupportsVideo: Bool
        let vehicleParked: Bool
        let providerAllowsPlayback: Bool
    }

    static func evaluate(_ requirements: Requirements) -> Status {
        guard requirements.appleEntitlementApproved,
              requirements.vehicleSupportsVideo,
              requirements.providerAllowsPlayback else {
            return .unavailable
        }
        return requirements.vehicleParked ? .eligible : .unavailable
    }

    /// Conservative default until entitlement, vehicle, and provider are verified.
    static var currentStatus: Status { .pendingVerification }
}
