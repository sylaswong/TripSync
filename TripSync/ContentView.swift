import SwiftUI

struct ContentView: View {
    @State private var store = TripStore()
    
    var body: some View {
        TabView {
            InspirationView()
                .tabItem { Label("灵感池", systemImage: "sparkles") }
            
            ItineraryView()
                .tabItem { Label("行程单", systemImage: "map.fill") }
            
            ExpenseView()
                .tabItem { Label("AA记账", systemImage: "yensign.circle.fill") }
            
            TeamView()
                .tabItem { Label("小队", systemImage: "person.3.fill") }
        }
        .tint(.orange)
        .environment(store)
    }
}
