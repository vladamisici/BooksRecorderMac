//
//  RecorderViewModel.swift
//  BooksAudioRecorder
//
//  Central coordinator that manages application state and orchestrates services.
//

import Foundation
import Combine
import AppKit

/// The central ViewModel that coordinates recording state and services
@MainActor
class RecorderViewModel: ObservableObject {
    
    // MARK: - Published State Properties (Task 7.1)
    
    /// Whether a recording is currently in progress
    @Published var isRecording: Bool = false
    
    /// Current recording duration in seconds
    @Published var recordingDuration: TimeInterval = 0
    
    /// The detected book title from the Books app
    @Published var currentBookTitle: String?
    
    /// URL of the last successfully saved recording
    @Published var lastSavedFile: URL?
    
    /// Current error message to display to the user
    @Published var errorMessage: String?
    
    /// Current permission status for required permissions
    @Published var permissionStatus: PermissionStatus = .unknown
    
    /// Current save directory (custom or default)
    @Published var currentSaveDirectory: URL
    
    // MARK: - Services
    
    private let audioCaptureService: AudioCaptureServiceProtocol
    private let bookTitleDetector: BookTitleDetectorProtocol
    private var fileManager: RecordingFileManagerProtocol
    private let permissionManager: PermissionManager
    
    // MARK: - Private Properties
    
    private var recordingStartTime: Date?
    private var timerCancellable: AnyCancellable?
    private var currentOutputURL: URL?
    
    // MARK: - Initialization
    
    init(
        audioCaptureService: AudioCaptureServiceProtocol = AudioCaptureService(),
        bookTitleDetector: BookTitleDetectorProtocol = BookTitleDetector(),
        fileManager: RecordingFileManagerProtocol = RecordingFileManager(),
        permissionManager: PermissionManager? = nil
    ) {
        self.audioCaptureService = audioCaptureService
        self.bookTitleDetector = bookTitleDetector
        self.fileManager = fileManager
        self.permissionManager = permissionManager ?? PermissionManager()
        self.currentSaveDirectory = fileManager.currentSaveDirectory
    }

    
    // MARK: - Recording Control Methods (Task 7.2)
    
    /// Starts a new recording session
    /// - Checks permissions, detects book title, and begins audio capture
    func startRecording() async {
        // Clear any previous error
        errorMessage = nil
        
        // Check permissions first
        await checkPermissions()
        guard permissionStatus == .granted else {
            errorMessage = "Required permissions are not granted. Please enable them in System Settings."
            return
        }
        
        // Check if Books app is running
        guard bookTitleDetector.isBooksAppRunning() else {
            errorMessage = RecorderError.booksAppNotRunning.errorDescription
            return
        }
        
        // Detect the current book title
        await detectCurrentBook()
        
        // Generate filename and prepare output URL
        let filename = fileManager.generateFilename(bookTitle: currentBookTitle)
        let saveDirectory = fileManager.currentSaveDirectory
        
        do {
            // Ensure save directory exists
            try fileManager.ensureDirectoryExists(saveDirectory)
            
            // Create unique URL for the recording
            let outputURL = fileManager.createUniqueURL(filename: filename, in: saveDirectory)
            currentOutputURL = outputURL
            
            // Start audio capture
            try await audioCaptureService.startCapture(outputURL: outputURL)
            
            // Update state
            isRecording = true
            recordingStartTime = Date()
            recordingDuration = 0
            
            // Start the duration timer
            startDurationTimer()
            
        } catch let error as RecorderError {
            errorMessage = error.errorDescription
            isRecording = false
        } catch {
            errorMessage = "Failed to start recording: \(error.localizedDescription)"
            isRecording = false
        }
    }
    
    /// Stops the current recording session
    /// - Stops audio capture, saves the file, and updates lastSavedFile
    func stopRecording() async {
        guard isRecording else { return }
        
        // Stop the duration timer
        stopDurationTimer()
        
        do {
            // Stop audio capture and get the saved file URL
            let savedURL = try await audioCaptureService.stopCapture()
            
            // Update state
            isRecording = false
            lastSavedFile = savedURL
            recordingStartTime = nil
            currentOutputURL = nil
            
        } catch let error as RecorderError {
            errorMessage = error.errorDescription
            isRecording = false
            recordingStartTime = nil
            
            // Clean up the output file if it exists
            if let outputURL = currentOutputURL {
                try? FileManager.default.removeItem(at: outputURL)
            }
            currentOutputURL = nil
        } catch {
            errorMessage = "Failed to stop recording: \(error.localizedDescription)"
            isRecording = false
            recordingStartTime = nil
            currentOutputURL = nil
        }
    }
    
    // MARK: - Timer Management
    
    /// Starts the recording duration timer using Timer.publish
    private func startDurationTimer() {
        timerCancellable = Timer.publish(every: 1.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self = self,
                      let startTime = self.recordingStartTime else { return }
                self.recordingDuration = Date().timeIntervalSince(startTime)
            }
    }
    
    /// Stops the recording duration timer
    private func stopDurationTimer() {
        timerCancellable?.cancel()
        timerCancellable = nil
    }

    
    // MARK: - Permission and Utility Methods (Task 7.3)
    
    /// Checks all required permissions and updates permissionStatus
    func checkPermissions() async {
        permissionStatus = await permissionManager.checkAllPermissions()
    }
    
    /// Gets detailed permission status for each permission type
    func getDetailedPermissionStatus() async -> [PermissionType: PermissionStatus] {
        return await permissionManager.getDetailedPermissionStatus()
    }
    
    /// Requests screen capture permission
    func requestScreenCapturePermission() async {
        await permissionManager.requestScreenCapturePermission()
        await checkPermissions()
    }
    
    /// Requests accessibility permission
    func requestAccessibilityPermission() {
        permissionManager.requestAccessibilityPermission(prompt: true)
    }
    
    /// Opens System Settings to the appropriate permission pane
    func openSystemSettings(for permission: PermissionType) {
        permissionManager.openSystemPreferences(for: permission)
    }
    
    /// Detects the current book title from the Books app and updates currentBookTitle
    func detectCurrentBook() async {
        currentBookTitle = await bookTitleDetector.detectCurrentBookTitle()
    }
    
    /// Checks if the Books app is currently running
    func isBooksAppRunning() -> Bool {
        return bookTitleDetector.isBooksAppRunning()
    }
    
    /// Opens the save location in Finder, revealing the last saved file
    func openSaveLocation() {
        if let fileURL = lastSavedFile {
            // Reveal the specific file in Finder
            NSWorkspace.shared.selectFile(fileURL.path, inFileViewerRootedAtPath: "")
        } else {
            // Open the current save directory
            NSWorkspace.shared.open(currentSaveDirectory)
        }
    }
    
    /// Clears the current error message
    func clearError() {
        errorMessage = nil
    }
    
    // MARK: - Save Location Methods (Task 10.1)
    
    /// Whether a custom save location is currently set
    var hasCustomSaveLocation: Bool {
        fileManager.customSaveDirectory != nil
    }
    
    /// Opens a folder picker to choose a custom save location
    func chooseSaveLocation() {
        let panel = NSOpenPanel()
        panel.title = "Choose Save Location"
        panel.message = "Select a folder where recordings will be saved"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = currentSaveDirectory
        
        if panel.runModal() == .OK, let selectedURL = panel.url {
            fileManager.customSaveDirectory = selectedURL
            currentSaveDirectory = fileManager.currentSaveDirectory
        }
    }
    
    /// Resets the save location to the default directory
    func resetSaveLocationToDefault() {
        fileManager.clearCustomSaveDirectory()
        currentSaveDirectory = fileManager.currentSaveDirectory
    }
    
    /// Formats the recording duration as a human-readable string (HH:MM:SS)
    var formattedDuration: String {
        let hours = Int(recordingDuration) / 3600
        let minutes = (Int(recordingDuration) % 3600) / 60
        let seconds = Int(recordingDuration) % 60
        
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
}
