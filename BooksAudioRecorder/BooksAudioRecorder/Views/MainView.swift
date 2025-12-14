//
//  MainView.swift
//  BooksAudioRecorder
//
//  Main recording interface with controls and status display
//

import SwiftUI

struct MainView: View {
    @ObservedObject var viewModel: RecorderViewModel
    
    var body: some View {
        VStack(spacing: 24) {
            // Book title section
            bookTitleSection
            
            // Recording status indicator
            recordingStatusSection
            
            // Control buttons
            controlButtonsSection
            
            Spacer()
            
            // Save location section
            saveLocationSection
            
            // Last saved file info
            lastSavedFileSection
            
            // Error message display
            if let errorMessage = viewModel.errorMessage {
                errorBanner(message: errorMessage)
            }
        }
        .padding(24)
        .frame(minWidth: 400, minHeight: 350)
        .task {
            await viewModel.detectCurrentBook()
        }
    }
    
    // MARK: - Book Title Section
    
    private var bookTitleSection: some View {
        VStack(spacing: 8) {
            Image(systemName: "book.fill")
                .font(.system(size: 32))
                .foregroundStyle(.secondary)

            
            if let bookTitle = viewModel.currentBookTitle, !bookTitle.isEmpty {
                Text(bookTitle)
                    .font(.title2)
                    .fontWeight(.medium)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                
                Text("Detected from Books app")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("No book detected")
                    .font(.title2)
                    .foregroundStyle(.secondary)
                
                Text("Open a book in the Books app")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
    }
    
    // MARK: - Recording Status Section
    
    private var recordingStatusSection: some View {
        VStack(spacing: 12) {
            if viewModel.isRecording {
                // Recording indicator
                HStack(spacing: 8) {
                    Circle()
                        .fill(.red)
                        .frame(width: 12, height: 12)
                        .overlay(
                            Circle()
                                .fill(.red.opacity(0.5))
                                .frame(width: 20, height: 20)
                        )
                    
                    Text("REC")
                        .font(.headline)
                        .foregroundStyle(.red)
                }
                
                // Elapsed time
                Text(viewModel.formattedDuration)
                    .font(.system(size: 48, weight: .light, design: .monospaced))
                    .foregroundStyle(.primary)
            } else {
                // Idle state
                Text("Ready to Record")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                
                Text("00:00")
                    .font(.system(size: 48, weight: .light, design: .monospaced))
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(height: 100)
    }
    
    // MARK: - Control Buttons Section
    
    private var controlButtonsSection: some View {
        HStack(spacing: 16) {
            // Start button
            Button(action: {
                Task {
                    await viewModel.startRecording()
                }
            }) {
                Label("Start", systemImage: "record.circle")
                    .frame(minWidth: 100)
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
            .disabled(viewModel.isRecording)
            .controlSize(.large)
            
            // Stop button
            Button(action: {
                Task {
                    await viewModel.stopRecording()
                }
            }) {
                Label("Stop", systemImage: "stop.circle")
                    .frame(minWidth: 100)
            }
            .buttonStyle(.bordered)
            .disabled(!viewModel.isRecording)
            .controlSize(.large)
        }
    }
    
    // MARK: - Save Location Section
    
    private var saveLocationSection: some View {
        VStack(spacing: 8) {
            Divider()
            
            HStack {
                Image(systemName: "folder.fill")
                    .foregroundStyle(.secondary)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Save Location")
                        .font(.callout)
                        .fontWeight(.medium)
                    
                    Text(viewModel.currentSaveDirectory.path)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                
                Spacer()
                
                Button(action: {
                    viewModel.chooseSaveLocation()
                }) {
                    Text("Change...")
                        .font(.callout)
                }
                .buttonStyle(.borderless)
                .disabled(viewModel.isRecording)
                
                if viewModel.hasCustomSaveLocation {
                    Button(action: {
                        viewModel.resetSaveLocationToDefault()
                    }) {
                        Image(systemName: "arrow.uturn.backward.circle")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.borderless)
                    .help("Reset to default location")
                    .disabled(viewModel.isRecording)
                }
            }
            .padding(.horizontal, 4)
        }
    }
    
    // MARK: - Last Saved File Section
    
    @ViewBuilder
    private var lastSavedFileSection: some View {
        if let lastFile = viewModel.lastSavedFile {
            VStack(spacing: 8) {
                Divider()
                
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    
                    Text("Last saved: \(lastFile.lastPathComponent)")
                        .font(.callout)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    
                    Spacer()
                    
                    Button(action: {
                        viewModel.openSaveLocation()
                    }) {
                        Label("Open folder", systemImage: "folder")
                            .font(.callout)
                    }
                    .buttonStyle(.borderless)
                }
                .padding(.horizontal, 4)
            }
        }
    }
    
    // MARK: - Error Banner
    
    private func errorBanner(message: String) -> some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.yellow)
            
            Text(message)
                .font(.callout)
                .lineLimit(2)
            
            Spacer()
            
            Button(action: {
                viewModel.clearError()
            }) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.borderless)
        }
        .padding(12)
        .background(.yellow.opacity(0.15))
        .cornerRadius(8)
    }
}

#Preview {
    MainView(viewModel: RecorderViewModel())
}
