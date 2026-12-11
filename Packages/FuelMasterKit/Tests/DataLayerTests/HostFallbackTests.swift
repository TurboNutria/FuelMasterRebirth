@testable import DataLayer
import DomainLayer
import Foundation
@testable import NetworkLayer
import Synchronization
import Testing

/// Answers per host: a fixture for hosts that are up, an error for the others. Records the hosts asked.
final class HostScriptedNetwork: NetworkServiceProtocol {
    private let failures: [String: NetworkError]
    private let fixture: String
    private let asked = Mutex<[String]>([])

    init(failures: [String: NetworkError], fixture: String = "EstacionesTerrestres_FiltroProvincia_28") {
        self.failures = failures
        self.fixture = fixture
    }

    var hostsAsked: [String] { asked.withLock { $0 } }

    func data(for request: NetworkRequest) async throws(NetworkError) -> Foundation.Data {
        let host = request.url.host() ?? ""
        asked.withLock { $0.append(host) }
        if let failure = failures[host] { throw failure }
        do { return try FixtureLoader.data(fixture) } catch { throw .invalidResponse }
    }

    func decode<T: Decodable & Sendable>(_ type: T.Type, from request: NetworkRequest) async throws(NetworkError) -> T {
        let body = try await data(for: request)
        do { return try JSONDecoder().decode(T.self, from: body) } catch { throw .decoding("\(error)") }
    }
}

@Suite("Ministry host fallback")
struct HostFallbackTests {
    let primary = "energia.serviciosmin.gob.es"
    let fallback = "fallback.example.test"

    private var hosts: [NetworkRepository] {
        [NetworkRepository(), NetworkRepository(base: URL(string: "https://\(fallback)/")!)]
    }

    @Test func usesOnlyTheCurrentMinistryHostByDefault() {
        #expect(NetworkRepository.ministryHosts.map { $0.provinces().url.host() } == [primary])
    }

    @Test func fallsBackAndRemembersTheHostThatAnswered() async throws {
        let network = HostScriptedNetwork(failures: [primary: .http(status: 503)])
        let repository = MinistryRepository(network: network, hosts: hosts)

        let snapshot = try await repository.currentPrices(province: ProvinceID("28"))
        #expect(snapshot.stations.count == 894)
        _ = try await repository.currentPrices(province: ProvinceID("28"))

        // The second request skips the host that was down.
        #expect(network.hostsAsked == [primary, fallback, fallback])
    }

    @Test func stillUsesTheFirstHostWhenItWorks() async throws {
        let network = HostScriptedNetwork(failures: [fallback: .http(status: 503)])
        _ = try await MinistryRepository(network: network, hosts: hosts).currentPrices(province: ProvinceID("28"))
        #expect(network.hostsAsked == [primary])
    }

    @Test func historyFallsBackToo() async throws {
        let network = HostScriptedNetwork(failures: [primary: .timedOut],
                                          fixture: "EstacionesTerrestresHist_FiltroProvinciaProducto_19-10-2026_28_4")
        let snapshot = try await MinistryRepository(network: network, hosts: hosts)
            .history(province: ProvinceID("28"), product: .diesel, day: Date(timeIntervalSince1970: 0))
        #expect(snapshot.prices.count > 800)
        #expect(network.hostsAsked == [primary, fallback])
    }

    /// One host unreachable and the other down reads as the server being down, not as no connection.
    @Test func reportsTheServerAsDownRatherThanOffline() async {
        let network = HostScriptedNetwork(failures: [primary: .http(status: 503), fallback: .offline])
        await #expect(throws: DomainError.serverUnavailable) {
            try await MinistryRepository(network: network, hosts: hosts).currentPrices(province: ProvinceID("28"))
        }
    }

    @Test func reportsOfflineWhenNoHostCanBeReached() async {
        let network = HostScriptedNetwork(failures: [primary: .offline, fallback: .offline])
        await #expect(throws: DomainError.offline) {
            try await MinistryRepository(network: network, hosts: hosts).currentPrices(province: ProvinceID("28"))
        }
    }
}
