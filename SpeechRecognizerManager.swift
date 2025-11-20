import Foundation
import Speech
import Combine

class SpeechRecognizerManager: ObservableObject {
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()

    @Published var isRecording = false
    @Published var recognizedText: String = ""
    @Published var availability: SFSpeechRecognizerAuthorizationStatus = .notDetermined
    @Published var errorDescription: String? = nil

    init() {
        requestAuthorization()
    }

    func requestAuthorization() {
        SFSpeechRecognizer.requestAuthorization { [weak self] authStatus in
            DispatchQueue.main.async {
                self?.availability = authStatus
            }
        }
    }

    func startRecording() {
        guard availability == .authorized else {
            errorDescription = "Speech recognition not authorized."
            return
        }
        
        guard !audioEngine.isRunning else {
            return
        }

        recognizedText = ""
        errorDescription = nil

        do {
            try startAudioSession()
            recognitionRequest = SFSpeechAudioBufferRecognitionRequest()

            guard let recognitionRequest = recognitionRequest else {
                fatalError("Unable to create an SFSpeechAudioBufferRecognitionRequest object")
            }
            recognitionRequest.shouldReportPartialResults = true

            let inputNode = audioEngine.inputNode
            
            recognitionTask = speechRecognizer?.recognitionTask(with: recognitionRequest) { [weak self] result, error in
                guard let self = self else { return }

                var isFinal = false
                if let result = result {
                    self.recognizedText = result.bestTranscription.formattedString
                    isFinal = result.isFinal
                }

                if error != nil || isFinal {
                    self.stopRecordingInternal()

                    if let error = error {
                        let nsError = error as NSError
                        if isFinal && !self.recognizedText.isEmpty && nsError.domain == "kAFAssistantErrorDomain" && nsError.code == 216 {
                            print("Speech recognition finished with final text. Error 216 occurred but is being ignored as non-critical in this case.")
                        } else {
                            DispatchQueue.main.async {
                                self.errorDescription = "Recognition error: \(error.localizedDescription)"
                            }
                        }
                    }
                }
            }

            let recordingFormat = inputNode.outputFormat(forBus: 0)
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { buffer, _ in
                self.recognitionRequest?.append(buffer)
            }

            audioEngine.prepare()
            try audioEngine.start()
            DispatchQueue.main.async {
                 self.isRecording = true
            }

        } catch {
            stopRecordingInternal()
            DispatchQueue.main.async {
                self.errorDescription = "Audio engine setup error: \(error.localizedDescription)"
            }
        }
    }

    func stopRecording() {
        stopRecordingInternal()
    }
    
    private func stopRecordingInternal() {
        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil
        
        do {
            try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        } catch {
            print("AudioSession setActive(false) failed: \(error)")
        }
        
        DispatchQueue.main.async {
            self.isRecording = false
        }
    }
    
    private func startAudioSession() throws {
        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
        try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
    }
}
