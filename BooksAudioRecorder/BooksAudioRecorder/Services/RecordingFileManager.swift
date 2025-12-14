//
//  RecordingFileManager.swift
//  BooksAudioRecorder
//
//  Manages file naming and storage locations for recordings.
//

import Foundation

/// Protocol defining the file management interface for recordings
protocol RecordingFileManagerProtocol {
    var defaultSaveDirectory: URL { get }
    var currentSaveDirectory: URL { get }
    var customSaveDirectory: URL? { get set }
    func generateFilename(bookTitle: String?) -> String
    func createUniqueURL(filename: String, in directory: URL) -> URL
    func ensureDirectoryExists(_ url: URL) throws
    func clearCustomSaveDirectory()
}

/// Manages recording file operations including naming and storage
class RecordingFileManager: RecordingFileManagerProtocol {
    
    // MARK: - UserDefaults Keys
    
    private enum UserDefaultsKeys {
        static let customSaveDirectory = "customSaveDirectory"
    }
    
    // MARK: - Properties
    
    /// Default save directory: ~/Music/Books Recordings/
    var defaultSaveDirectory: URL {
        FileManager.default.urls(for: .musicDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Books Recordings")
    }
    
    /// Custom save directory set by the user, persisted in UserDefaults
    var customSaveDirectory: URL? {
        get {
            guard let bookmarkData = UserDefaults.standard.data(forKey: UserDefaultsKeys.customSaveDirectory) else {
                return nil
            }
            
            var isStale = false
            do {
                let url = try URL(
                    resolvingBookmarkData: bookmarkData,
                    options: .withSecurityScope,
                    relativeTo: nil,
                    bookmarkDataIsStale: &isStale
                )
                
                // If bookmark is stale, try to refresh it
                if isStale {
                    if let refreshedData = try? url.bookmarkData(
                        options: .withSecurityScope,
                        includingResourceValuesForKeys: nil,
                        relativeTo: nil
                    ) {
                        UserDefaults.standard.set(refreshedData, forKey: UserDefaultsKeys.customSaveDirectory)
                    }
                }
                
                return url
            } catch {
                // If we can't resolve the bookmark, clear it
                UserDefaults.standard.removeObject(forKey: UserDefaultsKeys.customSaveDirectory)
                return nil
            }
        }
        set {
            if let url = newValue {
                // Store as security-scoped bookmark to maintain access across app launches
                do {
                    let bookmarkData = try url.bookmarkData(
                        options: .withSecurityScope,
                        includingResourceValuesForKeys: nil,
                        relativeTo: nil
                    )
                    UserDefaults.standard.set(bookmarkData, forKey: UserDefaultsKeys.customSaveDirectory)
                } catch {
                    // Fallback: store the path directly (may not work after app restart for sandboxed apps)
                    UserDefaults.standard.set(url.path, forKey: UserDefaultsKeys.customSaveDirectory)
                }
            } else {
                UserDefaults.standard.removeObject(forKey: UserDefaultsKeys.customSaveDirectory)
            }
        }
    }
    
    /// Returns the current save directory (custom if set, otherwise default)
    var currentSaveDirectory: URL {
        customSaveDirectory ?? defaultSaveDirectory
    }
    
    /// Clears the custom save directory, reverting to default
    func clearCustomSaveDirectory() {
        customSaveDirectory = nil
    }
    
    // MARK: - Directory Management
    
    /// Ensures the specified directory exists, creating it if necessary
    /// - Parameter url: The directory URL to ensure exists
    /// - Throws: Error if directory creation fails
    func ensureDirectoryExists(_ url: URL) throws {
        let fileManager = FileManager.default
        
        if !fileManager.fileExists(atPath: url.path) {
            try fileManager.createDirectory(
                at: url,
                withIntermediateDirectories: true,
                attributes: nil
            )
        }
    }

    
    // MARK: - Filename Generation
    
    /// Generates a filename based on the book title or falls back to timestamp
    /// - Parameter bookTitle: Optional book title to use for the filename
    /// - Returns: A sanitized filename (without extension)
    func generateFilename(bookTitle: String?) -> String {
        if let title = bookTitle, !title.isEmpty {
            return sanitizeFilename(title)
        }
        
        // Fallback to timestamp-based filename
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        return "Recording_\(formatter.string(from: Date()))"
    }
    
    /// Creates a unique URL for the file, appending a number if a file already exists
    /// - Parameters:
    ///   - filename: The base filename (without extension)
    ///   - directory: The directory where the file will be saved
    /// - Returns: A unique URL with .m4a extension
    func createUniqueURL(filename: String, in directory: URL) -> URL {
        let fileManager = FileManager.default
        let baseURL = directory.appendingPathComponent(filename).appendingPathExtension("m4a")
        
        // If file doesn't exist, return the base URL
        if !fileManager.fileExists(atPath: baseURL.path) {
            return baseURL
        }
        
        // Find a unique filename by appending numbers
        var counter = 1
        var uniqueURL: URL
        
        repeat {
            let numberedFilename = "\(filename) (\(counter))"
            uniqueURL = directory.appendingPathComponent(numberedFilename).appendingPathExtension("m4a")
            counter += 1
        } while fileManager.fileExists(atPath: uniqueURL.path)
        
        return uniqueURL
    }
    
    // MARK: - Private Helpers
    
    /// Sanitizes a string for use as a filename
    /// - Parameter filename: The original filename string
    /// - Returns: A sanitized filename safe for the filesystem
    private func sanitizeFilename(_ filename: String) -> String {
        // Characters not allowed in macOS filenames
        let invalidCharacters = CharacterSet(charactersIn: ":/\\?%*|\"<>")
        
        // Replace invalid characters with underscores
        var sanitized = filename
            .components(separatedBy: invalidCharacters)
            .joined(separator: "_")
        
        // Trim whitespace and dots from beginning/end
        sanitized = sanitized.trimmingCharacters(in: .whitespacesAndNewlines)
        sanitized = sanitized.trimmingCharacters(in: CharacterSet(charactersIn: "."))
        
        // Limit filename length (macOS has 255 byte limit, but we'll be conservative)
        let maxLength = 200
        if sanitized.count > maxLength {
            sanitized = String(sanitized.prefix(maxLength))
        }
        
        // If sanitization resulted in empty string, use fallback
        if sanitized.isEmpty {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
            sanitized = "Recording_\(formatter.string(from: Date()))"
        }
        
        return sanitized
    }
}
