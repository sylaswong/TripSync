import Foundation
import CoreLocation

enum PlaceCategory: String, Codable, CaseIterable {
    case food = "吃"
    case stay = "住"
    case play = "玩"
    case transport = "行"
    
    var icon: String {
        switch self {
        case .food: return "fork.knife"
        case .stay: return "bed.double.fill"
        case .play: return "camera.fill"
        case .transport: return "tram.fill"
        }
    }
}

enum Currency: String, Codable, CaseIterable {
    case cny = "CNY"
    case jpy = "JPY"
    case usd = "USD"
    
    var symbol: String {
        switch self {
        case .cny: return "¥"
        case .jpy: return "JP¥"
        case .usd: return "$"
        }
    }
    
    // 折算为人民币的参考汇率
    var rateToCNY: Double {
        switch self {
        case .cny: return 1.0
        case .jpy: return 0.048
        case .usd: return 7.25
        }
    }
}

struct Member: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var avatar: String
    var role: String
}

struct InspirationItem: Identifiable, Codable {
    var id: UUID = UUID()
    var name: String
    var category: PlaceCategory
    var estimatedCost: Int
    var note: String
    var latitude: Double
    var longitude: Double
    var voterIDs: Set<String> = []
}

struct ItineraryItem: Identifiable, Codable {
    var id: UUID = UUID()
    var day: Int
    var time: String
    var name: String
    var category: PlaceCategory
    var latitude: Double
    var longitude: Double
    var voucherNote: String // 共享凭证、确认码、门锁密码
    
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

struct Expense: Identifiable, Codable {
    var id: UUID = UUID()
    var title: String
    var amount: Double
    var currency: Currency
    var payerID: String
    var splitMemberIDs: Set<String>
    var date: Date = Date()
    
    var amountInCNY: Double {
        amount * currency.rateToCNY
    }
}

struct SettlementTransfer: Identifiable {
    let id = UUID()
    let from: Member
    let to: Member
    let amountCNY: Double
}

struct ChecklistItem: Identifiable, Codable {
    var id: UUID = UUID()
    var title: String
    var isDone: Bool = false
    var assigneeName: String
}
