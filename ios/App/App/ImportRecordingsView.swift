import SwiftUI
import AVFoundation
import UniformTypeIdentifiers

struct ImportRecordingsView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    @State private var isImporting = false
    @State private var importedCount = 0
    @State private var importedNames: [String] = []
    @State private var problems: [ImportProblem] = []
    @State private var resultNote: String?
    @State private var hasResult = false
    @State private var showingFilePicker = false
    @State private var importLog: [String] = []
    
    var body: some View {
        NavigationView {
            ScrollViewReader { scroller in
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 12) {
                        Image(systemName: "square.and.arrow.down")
                            .font(.system(size: 48))
                            .foregroundColor(.resSage)
                        
                        Text("Import Recordings")
                            .font(.resDisplay)
                            .foregroundColor(.resText)
                        
                        Text("Bring in audio you recorded elsewhere, like Voice Memos or files in iCloud Drive")
                            .font(.resBody)
                            .foregroundColor(.resTextMuted)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 32)
                    
                    // Instructions
                    VStack(alignment: .leading, spacing: 16) {
                        Text("How to Import")
                            .font(.resSemibold)
                            .foregroundColor(.resText)
                        
                        InstructionStep(
                            number: 1,
                            text: "Tap Choose Audio Files below"
                        )
                        
                        InstructionStep(
                            number: 2,
                            text: "Pick one or more .m4a, .mp3, or .wav files from Files, iCloud Drive, or anywhere else you keep them"
                        )
                        
                        InstructionStep(
                            number: 3,
                            text: "They're added to your recordings, ready to play"
                        )
                        
                        Text("Tip: to import a Voice Memo, open it in Voice Memos, tap Share, then Save to Files.")
                            .font(.resCaption)
                            .foregroundColor(.resTextMuted)
                    }
                    .padding(20)
                    .background(Color.resCard)
                    .cornerRadius(16)
                    
                    // Primary action: system file picker
                    Button(action: {
                        HapticManager.shared.selection()
                        showingFilePicker = true
                    }) {
                        HStack(spacing: 12) {
                            if isImporting {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            } else {
                                Image(systemName: "folder")
                                    .font(.system(size: 18))
                            }
                            Text(isImporting ? "Importing..." : "Choose Audio Files")
                                .font(.resBodyMd.weight(.semibold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.resSage)
                        .cornerRadius(16)
                    }
                    .disabled(isImporting)
                    
                    // Result of the last import, right under the button that started it
                    if hasResult && !isImporting {
                        ImportResultCard(
                            importedNames: importedNames,
                            problems: problems,
                            note: resultNote,
                            onDone: { dismiss() },
                            onImportMore: {
                                HapticManager.shared.selection()
                                showingFilePicker = true
                            }
                        )
                        .id("importResult")
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                    
                    // Secondary: files copied in from a Mac via Finder
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Copying from a Mac?")
                            .font(.resSemibold)
                            .foregroundColor(.resText)
                        
                        Text("Connect your iPhone, open Finder, select your iPhone, open the Files tab, and drag audio files into Resonance › Recordings. Then tap Scan Recordings Folder.")
                            .font(.resBodySm)
                            .foregroundColor(.resTextMuted)
                        
                        Button(action: scanForRecordings) {
                            HStack(spacing: 8) {
                                Image(systemName: "doc.text.magnifyingglass")
                                    .font(.system(size: 14))
                                Text("Scan Recordings Folder")
                                    .font(.resBodyMd.weight(.medium))
                            }
                            .foregroundColor(.resSage)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.resSageSoft)
                            .cornerRadius(12)
                        }
                        .disabled(isImporting)
                    }
                    .padding(20)
                    .background(Color.resCard)
                    .cornerRadius(16)
                    
                    #if DEBUG
                    // Developer-only: one-time migration package from the web app
                    Button(action: importFromJSON) {
                        HStack(spacing: 8) {
                            Image(systemName: "doc.badge.gearshape")
                                .font(.system(size: 14))
                            Text("Import JSON Package (debug)")
                                .font(.resCaption.weight(.medium))
                        }
                        .foregroundColor(.resTextMuted)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                    }
                    .disabled(isImporting)
                    #endif
                    
                    #if DEBUG
                    // Import log
                    if !importLog.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Import Log")
                                .font(.resSemibold)
                                .foregroundColor(.resText)
                            
                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(importLog.indices, id: \.self) { index in
                                    HStack(spacing: 8) {
                                        Image(systemName: importLog[index].hasPrefix("✅") ? "checkmark.circle.fill" : "info.circle.fill")
                                            .font(.system(size: 12))
                                            .foregroundColor(importLog[index].hasPrefix("✅") ? Color(hex: "#10B981") : .resTextMuted)
                                        
                                        Text(importLog[index])
                                            .font(.resCaption)
                                            .foregroundColor(.resTextMuted)
                                    }
                                }
                            }
                        }
                        .padding(20)
                        .background(Color.resCard)
                        .cornerRadius(16)
                    }
                    
                    // Technical Details
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Technical Details")
                            .font(.resSemibold)
                            .foregroundColor(.resText)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            DetailRow(label: "App Documents Path", value: getDocumentsDirectory().path)
                            DetailRow(label: "Recordings Folder", value: "Documents/Recordings/")
                            DetailRow(label: "Supported Formats", value: ".m4a, .mp3, .wav")
                            DetailRow(label: "Current Recordings", value: "\(appState.recordings.count)")
                        }
                    }
                    .padding(20)
                    .background(Color.resCard)
                    .cornerRadius(16)
                    #endif
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 100)
            }
            .background(Color.resBg)
            .onChange(of: isImporting) { importing in
                guard !importing, hasResult else { return }
                withAnimation(.easeOut(duration: 0.3)) {
                    scroller.scrollTo("importResult", anchor: .center)
                }
            }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark")
                            .foregroundColor(.resText)
                    }
                }
            }
            .fileImporter(
                isPresented: $showingFilePicker,
                allowedContentTypes: [.mpeg4Audio, .mp3, .wav],
                allowsMultipleSelection: true
            ) { result in
                switch result {
                case .success(let urls):
                    importPickedFiles(urls)
                case .failure(let error):
                    beginImport()
                    importLog = ["❌ Could not open files (\(error.localizedDescription))"]
                    finishImport(note: "The files couldn't be opened. Please try again.")
                }
            }
        }
    }
    
    /// Imports files chosen in the system file picker. The picker hands back
    /// security-scoped URLs outside the app sandbox (iCloud Drive, other apps),
    /// so each one is opened with scoped access and read through a file
    /// coordinator, which also downloads iCloud files that aren't local yet.
    private func importPickedFiles(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        beginImport()
        
        DispatchQueue.global(qos: .userInitiated).async {
            for url in urls {
                let fileName = url.deletingPathExtension().lastPathComponent
                let recordingId = UUID().uuidString
                let destURL = appState.audioManager.fileURL(for: recordingId)
                
                let accessing = url.startAccessingSecurityScopedResource()
                defer { if accessing { url.stopAccessingSecurityScopedResource() } }
                
                var copyError: Error?
                var coordinatorError: NSError?
                NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &coordinatorError) { readableURL in
                    do {
                        try? FileManager.default.removeItem(at: destURL)
                        try FileManager.default.copyItem(at: readableURL, to: destURL)
                    } catch {
                        copyError = error
                    }
                }
                
                if let error = copyError ?? coordinatorError {
                    DispatchQueue.main.async {
                        importLog.append("❌ Failed: \(fileName) (\(error.localizedDescription))")
                        problems.append(ImportProblem(name: fileName, reason: "Couldn't be copied. If it's in iCloud, check your connection and try again."))
                    }
                    continue
                }
                
                // Recordings are stored under a .m4a name whatever their real format.
                // AVAsset trusts the extension and reports 0s for an MP3 or WAV saved
                // that way; AVAudioPlayer (which playback uses) reads the content.
                let duration = (try? AVAudioPlayer(contentsOf: destURL))?.duration ?? 0
                guard duration.isFinite && duration > 0 else {
                    try? FileManager.default.removeItem(at: destURL)
                    DispatchQueue.main.async {
                        importLog.append("❌ Skipped: \(fileName) (not a playable audio file)")
                        problems.append(ImportProblem(name: fileName, reason: "Isn't a playable audio file."))
                    }
                    continue
                }
                
                DispatchQueue.main.async {
                    appState.addRecording(
                        id: recordingId,
                        title: fileName.replacingOccurrences(of: "_", with: " "),
                        text: "Imported recording",
                        category: nil
                    )
                    importedCount += 1
                    importedNames.append(fileName.replacingOccurrences(of: "_", with: " "))
                    importLog.append("✅ Imported: \(fileName)")
                }
            }
            
            DispatchQueue.main.async {
                finishImport()
            }
        }
    }
    
    private func beginImport() {
        isImporting = true
        importLog = []
        importedCount = 0
        importedNames = []
        problems = []
        resultNote = nil
        hasResult = false
    }
    
    /// Called on the main queue when an import run finishes.
    private func finishImport(note: String? = nil) {
        resultNote = note
        if importedCount > 0 {
            HapticManager.shared.success()
        } else if !problems.isEmpty {
            HapticManager.shared.error()
        }
        withAnimation(.easeOut(duration: 0.25)) {
            hasResult = true
            isImporting = false
        }
    }
    
    private func scanForRecordings() {
        beginImport()
        
        DispatchQueue.global(qos: .userInitiated).async {
            let recordingsDir = getDocumentsDirectory().appendingPathComponent("Recordings")
            
            // Create Recordings directory if it doesn't exist
            if !FileManager.default.fileExists(atPath: recordingsDir.path) {
                try? FileManager.default.createDirectory(at: recordingsDir, withIntermediateDirectories: true)
                DispatchQueue.main.async {
                    importLog.append("📁 Created Recordings folder")
                }
            }
            
            // Scan for audio files
            guard let files = try? FileManager.default.contentsOfDirectory(at: recordingsDir, includingPropertiesForKeys: nil) else {
                DispatchQueue.main.async {
                    importLog.append("❌ Could not read Recordings folder")
                    finishImport(note: "Couldn't open the Recordings folder. Try Choose Audio Files instead.")
                }
                return
            }
            
            let audioFiles = files.filter { file in
                let ext = file.pathExtension.lowercased()
                return ext == "m4a" || ext == "mp3" || ext == "wav"
            }
            
            DispatchQueue.main.async {
                importLog.append("🔍 Found \(audioFiles.count) audio file(s)")
            }
            
            // Process each file
            for file in audioFiles {
                let fileName = file.deletingPathExtension().lastPathComponent
                let fileId = fileName // Use filename as ID
                
                // The app keeps its own recordings in this same folder, so files that
                // already belong to a recording are expected here; skip them quietly.
                if appState.recordings.contains(where: { $0.id == fileId }) {
                    DispatchQueue.main.async {
                        importLog.append("⏭️ Skipped: \(fileName) (already imported)")
                    }
                    continue
                }
                
                // Get audio duration
                let asset = AVAsset(url: file)
                let duration = CMTimeGetSeconds(asset.duration)
                
                guard duration.isFinite && duration > 0 else {
                    DispatchQueue.main.async {
                        importLog.append("❌ Skipped: \(fileName) (invalid audio)")
                        problems.append(ImportProblem(name: fileName, reason: "Isn't a playable audio file."))
                    }
                    continue
                }
                
                // Recordings live in this folder as <id>.m4a. A dropped .m4a is
                // therefore already at its destination: removing the destination
                // first would delete the very file being imported.
                let destURL = appState.audioManager.fileURL(for: fileId)
                let alreadyInPlace = file.standardizedFileURL.path == destURL.standardizedFileURL.path
                
                do {
                    if !alreadyInPlace {
                        try? FileManager.default.removeItem(at: destURL) // Remove if exists
                        try FileManager.default.copyItem(at: file, to: destURL)
                    }
                    
                    // Create recording metadata
                    DispatchQueue.main.async {
                        appState.addRecording(
                            id: fileId,
                            title: fileName.replacingOccurrences(of: "_", with: " "),
                            text: "Imported recording",
                            category: nil
                        )
                        importedCount += 1
                        importedNames.append(fileName.replacingOccurrences(of: "_", with: " "))
                        importLog.append("✅ Imported: \(fileName)")
                    }
                    
                    // Delete original file after successful import
                    if !alreadyInPlace {
                        try? FileManager.default.removeItem(at: file)
                    }
                    
                } catch {
                    DispatchQueue.main.async {
                        importLog.append("❌ Failed: \(fileName) (\(error.localizedDescription))")
                        problems.append(ImportProblem(name: fileName, reason: "Couldn't be copied into the app."))
                    }
                }
            }
            
            DispatchQueue.main.async {
                if importedCount == 0 && problems.isEmpty {
                    importLog.append("ℹ️ No new files found in Recordings folder")
                    finishImport(note: "No new audio files are in the Recordings folder. Copy some in from a Mac with Finder, or use Choose Audio Files.")
                } else {
                    finishImport()
                }
            }
        }
    }
    
    private func importFromJSON() {
        beginImport()
        
        DispatchQueue.global(qos: .userInitiated).async {
            let docsDir = getDocumentsDirectory()
            let jsonPath = docsDir.appendingPathComponent("resonance-import.json")
            
            // Check if JSON file exists
            guard FileManager.default.fileExists(atPath: jsonPath.path) else {
                DispatchQueue.main.async {
                    importLog.append("❌ resonance-import.json not found")
                    importLog.append("ℹ️  Copy the JSON file via iTunes File Sharing first")
                    finishImport(note: "resonance-import.json not found in Documents.")
                }
                return
            }
            
            // Parse JSON
            guard let jsonData = try? Data(contentsOf: jsonPath),
                  let importPackage = try? JSONDecoder().decode(ImportPackage.self, from: jsonData) else {
                DispatchQueue.main.async {
                    importLog.append("❌ Could not parse JSON file")
                    finishImport(note: "resonance-import.json could not be read.")
                }
                return
            }
            
            DispatchQueue.main.async {
                importLog.append("📦 Found package with \(importPackage.recordings.count) recording(s)")
                importLog.append("📅 Exported: \(importPackage.exported.prefix(10))")
            }
            
            // Import each recording
            for (index, rec) in importPackage.recordings.enumerated() {
                // Check if already exists
                if appState.recordings.contains(where: { $0.id == rec.id }) {
                    DispatchQueue.main.async {
                        importLog.append("⏭️  [\(index + 1)/\(importPackage.recordings.count)] Skipped: \(rec.title)")
                    }
                    continue
                }
                
                // Check if audio file exists
                let audioSource = docsDir.appendingPathComponent(rec.audioFile)
                guard FileManager.default.fileExists(atPath: audioSource.path) else {
                    DispatchQueue.main.async {
                        importLog.append("❌ [\(index + 1)/\(importPackage.recordings.count)] Missing audio: \(rec.audioFile)")
                    }
                    continue
                }
                
                // Copy audio to app storage
                let destURL = appState.audioManager.fileURL(for: rec.id)
                try? FileManager.default.removeItem(at: destURL)
                
                do {
                    try FileManager.default.copyItem(at: audioSource, to: destURL)
                    
                    // Create recording with full metadata
                    let recording = Recording(
                        id: rec.id,
                        title: rec.title,
                        text: rec.text,
                        duration: rec.duration,
                        createdAt: ISO8601DateFormatter().date(from: rec.createdAt) ?? Date(),
                        isFavorite: rec.isFavorite,
                        listenCount: rec.listenCount,
                        category: rec.category,
                        affirmationId: rec.affirmationId,
                        isBestTake: rec.isBestTake
                    )
                    
                    DispatchQueue.main.async {
                        appState.recordings.insert(recording, at: 0)
                        appState.saveRecordings()
                        importedCount += 1
                        importedNames.append(rec.title)
                        importLog.append("✅ [\(index + 1)/\(importPackage.recordings.count)] \(rec.title)")
                    }
                    
                    // Clean up original
                    try? FileManager.default.removeItem(at: audioSource)
                    
                } catch {
                    DispatchQueue.main.async {
                        importLog.append("❌ [\(index + 1)/\(importPackage.recordings.count)] Failed: \(rec.title)")
                    }
                }
            }
            
            DispatchQueue.main.async {
                if importedCount == 0 {
                    importLog.append("ℹ️  No new recordings imported")
                }
                finishImport(note: importedCount == 0 ? "No new recordings in the package." : nil)
            }
        }
    }
    
    private func getDocumentsDirectory() -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
}

// MARK: - Import Package Models

struct ImportPackage: Codable {
    let version: String
    let exported: String
    let recordingsCount: Int
    let recordings: [ImportRecordingData]
}

struct ImportRecordingData: Codable {
    let id: String
    let audioFile: String
    let title: String
    let text: String
    let category: String?
    let duration: Double
    let createdAt: String
    let isFavorite: Bool
    let listenCount: Int
    let affirmationId: String?
    let isBestTake: Bool
}

// MARK: - Import Result

struct ImportProblem: Identifiable {
    let id = UUID()
    let name: String
    let reason: String
}

/// Plain-language summary of an import: what was added, what wasn't and why,
/// and where to go next.
struct ImportResultCard: View {
    let importedNames: [String]
    let problems: [ImportProblem]
    let note: String?
    let onDone: () -> Void
    let onImportMore: () -> Void
    
    private var succeeded: Bool { !importedNames.isEmpty }
    
    private var headline: String {
        if succeeded {
            let n = importedNames.count
            return n == 1 ? "1 recording added" : "\(n) recordings added"
        }
        return problems.isEmpty ? "Nothing to import" : "Nothing was imported"
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image(systemName: succeeded ? "checkmark.circle.fill" : "info.circle.fill")
                    .font(.system(size: 32))
                    .foregroundColor(succeeded ? .resSage : .resTextMuted)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(headline)
                        .font(.resSemibold)
                        .foregroundColor(.resText)
                    if succeeded {
                        Text("You'll find \(importedNames.count == 1 ? "it" : "them") in your Library.")
                            .font(.resBodySm)
                            .foregroundColor(.resTextMuted)
                    }
                }
            }
            
            if succeeded {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(importedNames.indices, id: \.self) { i in
                        HStack(spacing: 10) {
                            Image(systemName: "waveform")
                                .font(.system(size: 13))
                                .foregroundColor(.resSage)
                            Text(importedNames[i])
                                .font(.resBodyMd)
                                .foregroundColor(.resText)
                                .lineLimit(1)
                        }
                    }
                }
            }
            
            if !problems.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text(succeeded ? "Not imported" : "What happened")
                        .font(.resCaption.weight(.medium))
                        .foregroundColor(.resTextMuted)
                    ForEach(problems) { problem in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(problem.name)
                                .font(.resBodySm.weight(.medium))
                                .foregroundColor(.resText)
                                .lineLimit(1)
                            Text(problem.reason)
                                .font(.resCaption)
                                .foregroundColor(.resTextMuted)
                        }
                    }
                }
            }
            
            if let note {
                Text(note)
                    .font(.resBodySm)
                    .foregroundColor(.resTextMuted)
            }
            
            HStack(spacing: 12) {
                Button(action: onImportMore) {
                    Text(succeeded ? "Import More" : "Choose Files")
                        .font(.resBodyMd.weight(.medium))
                        .foregroundColor(.resSage)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.resSageSoft)
                        .cornerRadius(12)
                }
                if succeeded {
                    Button(action: onDone) {
                        Text("Done")
                            .font(.resBodyMd.weight(.semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.resSage)
                            .cornerRadius(12)
                    }
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.resCard)
        .cornerRadius(16)
    }
}

// MARK: - Supporting Views

struct InstructionStep: View {
    let number: Int
    let text: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.resBodyMd.weight(.bold))
                .foregroundColor(.white)
                .frame(width: 28, height: 28)
                .background(Color.resSage)
                .cornerRadius(14)
            
            Text(text)
                .font(.resBodySm)
                .foregroundColor(.resText)
        }
    }
}

struct DetailRow: View {
    let label: String
    let value: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.resCaption.weight(.medium))
                .foregroundColor(.resTextMuted)
            
            Text(value)
                .font(.resBodySm)
                .foregroundColor(.resText)
                .lineLimit(2)
        }
    }
}

// MARK: - Preview
#Preview {
    ImportRecordingsView()
        .environmentObject(AppState())
}
