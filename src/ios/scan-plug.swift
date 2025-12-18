import Foundation
import VisionKit
import Vision


@objc(ScanPlug) class ScanPlug: CDVPlugin, VNDocumentCameraViewControllerDelegate, UINavigationControllerDelegate  {
    var callbackId : String?
    var lastCommand: CDVInvokedUrlCommand?
    @objc(echo:)func echo(command: CDVInvokedUrlCommand) {
        let value = command.arguments[0] as? String ?? ""
        let x = "that is \(value)!"
        let d = ["msg": x]
        let result = CDVPluginResult(status: CDVCommandStatus.ok, messageAs: d)
        commandDelegate.send(result, callbackId: command.callbackId)
    }
    
    @objc(scanDocumentButton:) func scanDocumentButton(command: CDVInvokedUrlCommand) {
        self.callbackId = command.callbackId
        self.lastCommand = command
        DispatchQueue.main.async {
            let vc = VNDocumentCameraViewController()
            vc.delegate = self
            self.viewController?.present(vc, animated: false) // lower spec devices get out-of-sync with animation
        }
    }
    func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
        // Handle the scanned documents (images)
        controller.dismiss(animated: false)
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            var textRecog: [String] = []
            var imgs: [String] = []
            
            let resolver = { (txt: String, i: Int) in
                
                textRecog.append(txt)
            }
            for i in 0..<scan.pageCount {
                //var imageDic: [String:String] = ["img":"", "txt":""]
                //textRecog.append(imageDic)
                let scannedImage = scan.imageOfPage(at: i)
                self?.recognizeText(in: scannedImage, i ,completion: resolver)
                let imgData: Data = scannedImage.jpegData(compressionQuality: 0.78) ?? Data()
                imgs.append(imgData.base64EncodedString() )
            }
            //DispatchQueue.main.async {
            //print(textRecog.first!)

            let result = CDVPluginResult(status: CDVCommandStatus.ok, messageAs: ["txt": textRecog, "imgs": imgs])
            let cId:String = self?.lastCommand!.callbackId ?? ""
            
            self?.commandDelegate.send(result, callbackId: cId)
            //}
        }
        
        
    }
    
    func recognizeText(in image: UIImage, _ idx:Int ,completion: @escaping (String,Int) -> Void){
        var text: String = ""
        guard let cgImage = image.cgImage else { return }
           
       // Create and configure the request
       let request = VNRecognizeTextRequest { (request, error) in
           guard let observations = request.results as? [VNRecognizedTextObservation] else { return }
           
           let recognizedStrings = observations.compactMap { observation in
               observation.topCandidates(1).first?.string
           }.joined(separator: "\n")
           
           
           //print("Recognized Text: \(recognizedStrings)")
            text = recognizedStrings
            
            completion(text,idx)
           
       }
       
       request.recognitionLevel = .accurate
       request.usesLanguageCorrection = true

       // Perform the request
        //DispatchQueue.global(qos: .userInitiated).async {
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            try? handler.perform([request])
        //}
        
    }

    func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
        controller.dismiss(animated: true, completion: nil)
    }

    func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
        print("Document camera failed with error: \(error.localizedDescription)")
        controller.dismiss(animated: true, completion: nil)
    }
}
