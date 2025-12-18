import UIKit
import AVFoundation
import VisionKit // Import VisionKit framework

class CameraViewController: UIViewController, VNDocumentCameraViewControllerDelegate, AVCapturePhotoCaptureDelegate {

    var captureSession: AVCaptureSession!
    var previewLayer: AVCaptureVideoPreviewLayer!
    var photoOutput: AVCapturePhotoOutput!
    
    // UI Buttons (connect these in your Storyboard/programmatically)
    @IBOutlet weak var captureImageButton: UIButton!
    @IBOutlet weak var scanDocumentButton: UIButton!
    let cameraPreviewView: UIView = {
        let view = UIView()
        view.backgroundColor = .black
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        configureUI()
        // setupCameraSession()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = cameraPreviewView.bounds
    }

    

    // MARK: - AVFoundation Custom Camera Setup
    func setupCameraSession() {
        captureSession = AVCaptureSession()
        captureSession.sessionPreset = .photo // For high resolution photos

        guard let backCamera = AVCaptureDevice.default(for: .video) else {
            print("Unable to access back camera!")
            return
        }

        do {
            let input = try AVCaptureDeviceInput(device: backCamera)
            
            photoOutput = AVCapturePhotoOutput()
            if let output = photoOutput{
                if captureSession.canAddInput(input) && captureSession.canAddOutput(output) {
                    captureSession.addInput(input)
                    captureSession.addOutput(output)
                    setupPreviewLayer()
                    DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                        self?.captureSession.startRunning()
                    }
                    DispatchQueue.main.async{
                        self.cameraPreviewView.frame = self.view.bounds
                    }
                }
            }
            
        } catch {
            print("Error setting up camera input: \(error.localizedDescription)")
            return
        }
    }
    
     private func setupPreviewLayer() {
         previewLayer = AVCaptureVideoPreviewLayer(session: captureSession)
         previewLayer.videoGravity = .resizeAspectFill
         cameraPreviewView.layer.addSublayer(previewLayer)
        
    }

    // MARK: - Button Actions
    @IBAction func captureImageTapped(_ sender: UIButton) {
        let settings = AVCapturePhotoSettings()
        photoOutput.capturePhoto(with: settings, delegate: self)
    }

    @IBAction func scanDocumentTapped(_ sender: UIButton) {
        let documentCameraController = VNDocumentCameraViewController()
        documentCameraController.delegate = self
        present(documentCameraController, animated: true, completion: nil)
    }

    // MARK: - AVCapturePhotoCaptureDelegate
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        guard let imageData = photo.fileDataRepresentation(),
              let capturedImage = UIImage(data: imageData) else {
            return
        }
        // Handle the captured image (e.g., display it, save it)
        print("Image captured: \(capturedImage.size)")
    }

    // MARK: - VNDocumentCameraViewControllerDelegate
    func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
        // Handle the scanned documents (images)
        for i in 0..<scan.pageCount {
            let scannedImage = scan.imageOfPage(at: i)
            print("Scanned page \(i + 1) image size: \(scannedImage.size)")
            // You can process, save, or display these images here
        }
        controller.dismiss(animated: true, completion: nil)
    }

    func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
        controller.dismiss(animated: true, completion: nil)
    }

    func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
        print("Document camera failed with error: \(error.localizedDescription)")
        controller.dismiss(animated: true, completion: nil)
    }
    
    func configureUI(){
        self.view.addSubview(cameraPreviewView)
        view.addSubview(scanDocumentButton)
        scanDocumentButton.addTarget(self, action: #selector(scanDocumentTapped(_:)), for: .touchUpInside)
        setupCameraSession()
        NSLayoutConstraint.activate([
            cameraPreviewView.topAnchor.constraint(equalTo: view.topAnchor),
            cameraPreviewView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            cameraPreviewView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            cameraPreviewView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ]);

        NSLayoutConstraint.activate([
            scanDocumentButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20),
            scanDocumentButton.centerXAnchor.constraint(equalTo: view.centerXAnchor, constant: -80),
            scanDocumentButton.widthAnchor.constraint(equalToConstant: 120),
            scanDocumentButton.heightAnchor.constraint(equalToConstant: 50)
        ])
    }
}
