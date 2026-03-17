//
//  CycleFlow2_0App.swift
//  CycleFlow2.0
//
//  Created by Ken  on 3/17/26.
//

import SwiftUI
import SwiftData

@main
struct CycleFlow2_0App: App {
    private let sharedModelContainer = AppModelContainer.make()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}
