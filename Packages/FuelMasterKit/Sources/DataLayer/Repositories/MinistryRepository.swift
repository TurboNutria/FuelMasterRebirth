import DomainLayer
import Foundation
import NetworkLayer
import Synchronization

/// Prices from the ministry's public REST service (v1 data source).
///
/// The API is served from more than one host. Each request starts with the host that last
/// answered and moves on to the next when it fails, so a host that's down costs its retries once
/// rather than on every province.
public struct MinistryRepository: StationRemoteRepository {
    private let network: any NetworkServiceProtocol
    private let hosts: [NetworkRepository]
    private let preferredHost: HostPreference

    public init(network: any NetworkServiceProtocol, hosts: [NetworkRepository] = NetworkRepository.ministryHosts) {
        precondition(!hosts.isEmpty, "MinistryRepository needs at least one host")
        self.network = network
        self.hosts = hosts
        self.preferredHost = HostPreference()
    }

    public func currentPrices(province: ProvinceID) async throws -> ProvinceSnapshot {
        let list = try await fetch { $0.currentPrices(province: province) }
        guard let date = MinistryDates.parse(list.date) else { throw DomainError.unreadableResponse }
        let stations = list.stations.compactMap { StationMapper.station(from: $0) }
        return ProvinceSnapshot(provinceID: province, stations: stations, snapshotDate: date)
    }

    public func history(province: ProvinceID, product: Product, day: Date) async throws -> HistorySnapshot {
        let list = try await fetch { $0.history(province: province, product: product, day: day) }
        var prices: [StationID: Decimal] = [:]
        for dto in list.stations {
            guard dto.saleType.uppercased() != "R", let amount = MinistryNumbers.decimal(dto.productPrice) else { continue }
            prices[StationID(dto.id)] = amount
        }
        return HistorySnapshot(provinceID: province, product: product, day: day, prices: prices)
    }

    private func fetch(_ request: (NetworkRepository) -> NetworkRequest) async throws(DomainError) -> StationListDTO {
        let first = preferredHost.index
        var errors: [DomainError] = []
        for offset in hosts.indices {
            let index = (first + offset) % hosts.count
            do {
                let list = try await fetch(request(hosts[index]))
                preferredHost.index = index
                return list
            } catch {
                errors.append(error)
            }
        }
        throw Self.reported(errors)
    }

    private func fetch(_ request: NetworkRequest) async throws(DomainError) -> StationListDTO {
        let list: StationListDTO
        do {
            list = try await network.decode(StationListDTO.self, from: request)
        } catch {
            throw Self.map(error)
        }
        guard list.result.uppercased() == "OK" else { throw .serverUnavailable }
        return list
    }

    static func map(_ error: NetworkError) -> DomainError {
        switch error {
        case .offline: .offline
        case .timedOut, .http, .invalidResponse: .serverUnavailable
        case .decoding: .unreadableResponse
        }
    }

    /// When every host failed: a host that couldn't be reached reads as offline, so any other
    /// failure says more about what went wrong.
    static func reported(_ errors: [DomainError]) -> DomainError {
        errors.first { $0 != .offline } ?? .offline
    }
}

/// The host that last answered, shared by every copy of a repository.
private final class HostPreference: Sendable {
    private let stored = Mutex(0)

    var index: Int {
        get { stored.withLock { $0 } }
        set { stored.withLock { $0 = newValue } }
    }
}
