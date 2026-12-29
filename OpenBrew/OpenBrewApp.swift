//
//  OpenBrewApp.swift
//  OpenBrew
//
//  Created by Ashish Paliwal on 5/4/26.
//

import SwiftUI

@main
struct OpenBrewApp: App {
    @State private var appState = AppState()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(appState)
        }
    }
}
