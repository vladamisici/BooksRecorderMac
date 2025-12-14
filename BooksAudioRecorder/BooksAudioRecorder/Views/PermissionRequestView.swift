//
//  PermissionRequestView.swift
//  BooksAudioRecorder
//
//  View for requesting and guiding users through permission setup
//

import SwiftUI

struct PermissionRequestView: View {
    @ObservedObject var viewModel: RecorderViewModel
    @State private var permissionDetails: [PermissionType: PermissionStatus] = [:]
    
    var body: some View {
        VStack(spacing: 24) {
            // Header
            headerSection
            
            // Permission items
            VStack(spacing: 16) {
                permissionItem(
                    type: .screenRecording,
                    title: "Screen Recording",
                    description: "Required to capture system audio from the Books app.",
                    status: permissionDetails[.screenRecording] ?? .unknown
                )
                
                permissionItem(
                    type: .accessibility,
                    title: "Accessibility",
                    description: "Required to detect the current book title from the Books app.",
                    status: permissionDetails[.accessibility] ?? .unknown
                )
            }
            
            Spacer()
            
            // Instructions
            instructionsSection
            
            // Refresh button
            Button(action: {
                Task {
                    await refreshPermissions()
                }
            }) {
                Label("Check Permissions Again", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.bordered)
        }
        .padding(24)
        .frame(minWidth: 450, minHeight: 400)

        .task {
            await refreshPermissions()
        }
    }
    
    // MARK: - Header Section
    
    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "lock.shield")
                .font(.system(size: 48))
                .foregroundStyle(.orange)
            
            Text("Permissions Required")
                .font(.title)
                .fontWeight(.semibold)
            
            Text("Books Audio Recorder needs the following permissions to capture audio and detect book titles.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }
    
    // MARK: - Permission Item
    
    private func permissionItem(
        type: PermissionType,
        title: String,
        description: String,
        status: PermissionStatus
    ) -> some View {
        HStack(alignment: .top, spacing: 12) {
            // Status icon
            statusIcon(for: status)
                .frame(width: 24, height: 24)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                
                Text(description)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            // Open Settings button
            if status != .granted {
                Button("Open Settings") {
                    viewModel.openSystemSettings(for: type)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
        }
        .padding(16)
        .background(status == .granted ? Color.green.opacity(0.1) : Color.orange.opacity(0.1))
        .cornerRadius(12)
    }
    
    // MARK: - Status Icon
    
    @ViewBuilder
    private func statusIcon(for status: PermissionStatus) -> some View {
        switch status {
        case .granted:
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
                .font(.title2)
        case .denied, .restricted:
            Image(systemName: "xmark.circle.fill")
                .foregroundStyle(.red)
                .font(.title2)
        case .unknown:
            Image(systemName: "questionmark.circle.fill")
                .foregroundStyle(.orange)
                .font(.title2)
        }
    }
    
    // MARK: - Instructions Section
    
    private var instructionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("How to enable permissions:")
                .font(.headline)
            
            VStack(alignment: .leading, spacing: 8) {
                instructionStep(number: 1, text: "Click \"Open Settings\" next to each permission")
                instructionStep(number: 2, text: "Find \"Books Audio Recorder\" in the list")
                instructionStep(number: 3, text: "Toggle the switch to enable the permission")
                instructionStep(number: 4, text: "Return to this app and click \"Check Permissions Again\"")
            }
        }
        .padding(16)
        .background(Color.secondary.opacity(0.1))
        .cornerRadius(12)
    }
    
    private func instructionStep(number: Int, text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text("\(number).")
                .font(.callout)
                .fontWeight(.medium)
                .foregroundStyle(.secondary)
                .frame(width: 20, alignment: .leading)
            
            Text(text)
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }
    
    // MARK: - Helper Methods
    
    private func refreshPermissions() async {
        permissionDetails = await viewModel.getDetailedPermissionStatus()
        await viewModel.checkPermissions()
    }
}

#Preview {
    PermissionRequestView(viewModel: RecorderViewModel())
}
