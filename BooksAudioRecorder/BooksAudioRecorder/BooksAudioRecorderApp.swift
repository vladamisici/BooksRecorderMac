//
//  BooksAudioRecorderApp.swift
//  BooksAudioRecorder
//
//  A macOS app to capture audio from Apple Books text-to-speech
//

import SwiftUI

@main
struct BooksAudioRecorderApp: App {
    /// Shared ViewModel between main window and menu bar
    @StateObject private var viewModel = RecorderViewModel()
    
    /// Environment to open windows
    @Environment(\.openWindow) private var openWindow
    
    var body: some Scene {
        // Main application window
        WindowGroup {
            ContentView(viewModel: viewModel)
        }
        
        // Menu bar integration (Requirement 4.2)
        MenuBarExtra {
            MenuBarView(viewModel: viewModel)
        } label: {
            // Recording status icon (Requirement 4.3)
            Label {
                Text("Books Recorder")
            } icon: {
                Image(systemName: viewModel.isRecording ? "record.circle.fill" : "mic.circle")
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(viewModel.isRecording ? .red : .primary)
            }
        }
    }
}

// MARK: - Menu Bar View

/// Menu bar dropdown view with recording controls
struct MenuBarView: View {
    @ObservedObject var viewModel: RecorderViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Recording status section
            if viewModel.isRecording {
                recordingStatusSection
                Divider()
            } else if let bookTitle = viewModel.currentBookTitle {
                currentBookSection(title: bookTitle)
                Divider()
            }
            
            // Recording controls
            recordingControlsSection
            
            Divider()
            
            // App controls
            appControlsSection
        }
    }
    
    // MARK: - Recording Status Section
    
    private var recordingStatusSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Circle()
                    .fill(.red)
                    .frame(width: 8, height: 8)
                Text("Recording...")
                    .font(.headline)
            }
            
            Text(viewModel.formattedDuration)
                .font(.system(.body, design: .monospaced))
                .foregroundStyle(.secondary)
            
            if let bookTitle = viewModel.currentBookTitle {
                Text(bookTitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
    
    // MARK: - Current Book Section
    
    private func currentBookSection(title: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Current Book")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(title)
                .font(.body)
                .lineLimit(2)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
    
    // MARK: - Recording Controls Section
    
    private var recordingControlsSection: some View {
        Group {
            if viewModel.isRecording {
                Button {
                    Task {
                        await viewModel.stopRecording()
                    }
                } label: {
                    Label("Stop Recording", systemImage: "stop.fill")
                }
            } else {
                Button {
                    Task {
                        await viewModel.startRecording()
                    }
                } label: {
                    Label("Start Recording", systemImage: "record.circle")
                }
                .disabled(viewModel.permissionStatus != .granted)
            }
        }
    }
    
    // MARK: - App Controls Section
    
    private var appControlsSection: some View {
        Group {
            // Open save location if there's a last saved file
            if viewModel.lastSavedFile != nil {
                Button {
                    viewModel.openSaveLocation()
                } label: {
                    Label("Show Last Recording", systemImage: "folder")
                }
            }
            
            Divider()
            
            // Quit button
            Button {
                NSApplication.shared.terminate(nil)
            } label: {
                Label("Quit Books Recorder", systemImage: "power")
            }
            .keyboardShortcut("q", modifiers: .command)
        }
    }
}
