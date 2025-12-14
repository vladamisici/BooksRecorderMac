//
//  ContentView.swift
//  BooksAudioRecorder
//
//  Main content view with permission-based routing
//

import SwiftUI

struct ContentView: View {
    @ObservedObject var viewModel: RecorderViewModel
    @State private var isCheckingPermissions = true
    
    var body: some View {
        Group {
            if isCheckingPermissions {
                // Loading state while checking permissions
                loadingView
            } else if viewModel.permissionStatus == .granted {
                // Show main recording interface when permissions are granted
                MainView(viewModel: viewModel)
            } else {
                // Show permission request view when permissions are missing
                PermissionRequestView(viewModel: viewModel)
            }
        }
        .task {
            await checkPermissionsOnAppear()
        }
        .onChange(of: viewModel.permissionStatus) { newStatus in
            // Update loading state when permission status changes
            if newStatus != .unknown {
                isCheckingPermissions = false
            }
        }
    }
    
    // MARK: - Loading View
    
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.5)
            
            Text("Checking permissions...")
                .font(.headline)
                .foregroundStyle(.secondary)
        }
        .frame(minWidth: 400, minHeight: 300)
    }
    
    // MARK: - Helper Methods
    
    private func checkPermissionsOnAppear() async {
        await viewModel.checkPermissions()
        isCheckingPermissions = false
    }
}

#Preview {
    ContentView(viewModel: RecorderViewModel())
}
