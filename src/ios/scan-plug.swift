import Foundation
import VisionKit
import Vision
import MLKitTextRecognition
import MLKitVision

struct RBx {
    let key: String
    let box: Bx
    func toDict() -> [String:Any]
    {
        return ["key":key, "box":box.toDict()]
    }
}

struct Bx {
    let x: Double
    let y: Double
    let width: Double
    let height: Double
    init(from rect: CGRect) {
        self.x = Double(rect.origin.x)
        self.y = Double(rect.origin.y)
        self.height = Double(rect.size.height)
        self.width = Double(rect.size.width)
    }
    func toDict() -> [String:Double] {
        return ["x":x, "y":y, "width":width, "height":height]
    }
}

@objc(ScanPlug) class ScanPlug: CDVPlugin, VNDocumentCameraViewControllerDelegate, UINavigationControllerDelegate  {
    var callbackId : String?
    var lastCommand: CDVInvokedUrlCommand?
    var pendingResult: CDVPluginResult?
    var documentCameraVC: VNDocumentCameraViewController?
    
    override func pluginInitialize() {
        NotificationCenter.default.addObserver(self, selector: #selector(webViewReady), name: NSNotification.Name.CDVPageDidLoad, object: nil)
    }
    
    @objc func webViewReady() {
        if let result = pendingResult, let cb = callbackId{
            commandDelegate.send(result, callbackId: cb)
            pendingResult = nil
            callbackId = nil
        }
    }
    
    @objc(echo:)func echo(command: CDVInvokedUrlCommand) {
        let value = command.arguments[0] as? String ?? ""
        let x = "that is \(value)!"
        let d = ["msg": x]
        let result = CDVPluginResult(status: CDVCommandStatus.ok, messageAs: d)
        commandDelegate.send(result, callbackId: command.callbackId)
    }
    
    
    func clearTmp() {
        let fileMan = FileManager.default
        let tmp = fileMan.temporaryDirectory
        do {
            let urls = try fileMan.contentsOfDirectory(at:tmp, includingPropertiesForKeys: nil)
            let net = urls.filter{ $0.path.contains("/sp_")}
            for url in net {
                try fileMan.removeItem(at: url )
            }
        } catch {
            print(error.localizedDescription)
        }
    }
    
    @objc(scanDocumentButton:) func scanDocumentButton(command: CDVInvokedUrlCommand) {
        self.commandDelegate.run(inBackground: {
            self.callbackId = command.callbackId
            self.lastCommand = command
            DispatchQueue.main.async {
                let vc = VNDocumentCameraViewController()
                vc.delegate = self
                self.documentCameraVC = vc  // Store reference
                self.clearTmp()
                self.viewController?.present(vc, animated: false)
            }
        })
    }
    @objc func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
        // Handle the scanned documents (ima
        DispatchQueue.main.async {
            let timestamp = Int64(Date().timeIntervalSince1970 * 1000)
            controller.dismiss(animated: false)
            var imgs: [String] = []
            
            for i in 0..<scan.pageCount {
                let scannedImage = scan.imageOfPage(at: i)
                let imgData: Data = scannedImage.jpegData(compressionQuality: 0.78) ?? Data()
                imgs.append(self.saveToFileManager(data: imgData, fileName: "sp_\(i)_\(timestamp).jpg")!.absoluteString)
            }

            let result = CDVPluginResult(status: CDVCommandStatus.ok, messageAs: ["imgs": imgs])
            let cId:String = self.lastCommand!.callbackId ?? ""
            if (self.commandDelegate != nil) {
                self.commandDelegate.send(result, callbackId: cId)
            } else {
                self.pendingResult = result
                self.callbackId = self.lastCommand!.callbackId
            }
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
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        try? handler.perform([request])
        
    }
    
    func saveToFileManager(data: Data, fileName: String) -> URL? {
        let fileManager = FileManager.default.temporaryDirectory
        let fileURL = fileManager.appendingPathComponent(fileName)
        
        do {
            try data.write(to: fileURL)
            
            return fileURL
        } catch {
            print(" \(error)")
            return nil
        }
    }

    @objc func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
        controller.dismiss(animated: true, completion: nil)
    }

    @objc func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
        print("Document camera failed with error: \(error.localizedDescription)")
        controller.dismiss(animated: true, completion: nil)
    }
    
    @objc(listTemporaryStorage:) func listTemporaryStorage(command: CDVInvokedUrlCommand) {
        self.commandDelegate.run(inBackground: {
            let fileManager = FileManager.default;
            let dir = fileManager.temporaryDirectory;
            do {
                let urls = try fileManager.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil )
                let live = urls.filter { $0.path.contains("/sp_") }.map { $0.path }
                let result = CDVPluginResult(status:CDVCommandStatus.ok, messageAs: ["paths": live])
                self.commandDelegate.send(result, callbackId: command.callbackId )
            } catch {
                let result = CDVPluginResult(status:CDVCommandStatus.error, messageAs: "did not work out")
                self.commandDelegate.send(result, callbackId: command.callbackId )
            }
            
        })
    }
    
    @objc(getFileStr:) func getFileStr(command: CDVInvokedUrlCommand) {
        self.commandDelegate.run(inBackground:{
            let path = command.arguments[0] as! String
            let imgUrl = URL(fileURLWithPath: path);
            do {
                let imageData = try Data(contentsOf: imgUrl)
                let result = CDVPluginResult(status:CDVCommandStatus.ok, messageAs: ["img":"data:image/jpeg;base64,\(imageData.base64EncodedString())"])
                self.commandDelegate.send(result,callbackId: command.callbackId)
            } catch {
                let result = CDVPluginResult(status:CDVCommandStatus.error, messageAs: ["error":"\(error.localizedDescription)"])
                self.commandDelegate.send(result,callbackId: command.callbackId)
            }
        })
    }

    @objc(getTextFromImg:) func getTextFromImg(command: CDVInvokedUrlCommand) {
        self.commandDelegate.run(inBackground:{
            guard let imgPath = command.arguments[0] as? String else {
                let errorRes = CDVPluginResult(status:.error, messageAs: "img path is not valid")
                self.commandDelegate.send(errorRes, callbackId: command.callbackId)
                return
            }
            let imgUrl = URL(fileURLWithPath: imgPath);
            do {
                let imgData = try Data(contentsOf: imgUrl)
                let img = UIImage(data: imgData)!
                let vimg = VisionImage(image: img)
                vimg.orientation = img.imageOrientation
                let textRecognizer = TextRecognizer.textRecognizer(options: TextRecognizerOptions())

                textRecognizer.process(vimg) { result, error in
                    if let error = error {
                        let errorRes = CDVPluginResult(status:.error, messageAs: error.localizedDescription)
                        self.commandDelegate.send(errorRes, callbackId: command.callbackId)
                        return
                    }
                    guard let result = result else {
                        let errorRes = CDVPluginResult(status:.error, messageAs: "No text recognized")
                        self.commandDelegate.send(errorRes, callbackId: command.callbackId)
                        return
                    }
                    let recognizedText = result.text
                    
                    var textLines: [[String:Any]] =  []
                    for block in result.blocks {
                        for line in block.lines {
                            let dct = self.nsValueToDict(points: line.cornerPoints as [NSValue])
                            textLines.append(["key":line.text,"points": dct])
                        }
                    }
                    let res = CDVPluginResult(status:.ok, messageAs: ["text": recognizedText, "blocks": textLines ])
                    self.commandDelegate.send(res, callbackId: command.callbackId)
                }
            } catch {
                let errorRes = CDVPluginResult(status:.error, messageAs: error.localizedDescription)
                self.commandDelegate.send(errorRes, callbackId: command.callbackId)
            }
        })
    }
    
    func nsValueToDict(points: [NSValue] ) -> [[String:Double]] {
        let listOfPoints = points.map { $0.cgPointValue as CGPoint }
        return listOfPoints.map {["x": $0.x, "y": $0.y]}
    }
    
    func findTextTotal(boxes: [RBx], keys: [String] ) -> [String:String] {
       
        let listOfPoints: [RBx] = boxes.filter{ b in
            return keys.contains { b.key.localizedCaseInsensitiveContains($0) }
        }
        
        // calculate intersection of boxes
        let point = listOfPoints.first
        let box = point?.box
        let y = box?.y as? Double ?? 0.0
        let height = box?.height as? Double ?? 0.0
        let band = y + (height/2)
        let value = boxes.filter{ fx in
            let fxb = fx.box
            let fy = fxb.y
            let fh = fxb.height
            let fy2 = fy + fh
            return band > fy  && band < fy2 + 0.012
        }
        let fallback = boxes.firstIndex(where: { $0.key == point?.key }) ?? 0
        let index = fallback==0 ? boxes.count - 1: fallback + 1
        
        let listOfAmount = boxes.filter{ $0.key.contains(/R*\d{1,5}\.\d{2}/) }
        
        let val = value.last?.key ?? boxes[index].key
        
        return ["TOTAL":val]
        
        
    }
    
    @objc(getTextFromURL:) func getTextFromURL(command: CDVInvokedUrlCommand) {
        self.commandDelegate.run(inBackground:{
            let path = command.arguments[0] as! String
            let imgUrl = URL(fileURLWithPath: path);
            do {
                let imgData = try Data(contentsOf: imgUrl)
                let img = UIImage(data: imgData)!
                guard let cgImage = img.cgImage else {
                    let errorRes = CDVPluginResult(status:.error, messageAs: "img path is not valid")
                    self.commandDelegate.send(errorRes, callbackId: command.callbackId)
                    return
                }
                
                let request = VNRecognizeTextRequest { (request, error) in
                    guard let observations = request.results as? [VNRecognizedTextObservation] else { return }
                    
                    let recognizedStrings = observations.compactMap { observation in
                        observation.topCandidates(1).first?.string
                    }.joined(separator: "\n")
                    
                    var boxes: [RBx] = []
                    for observation in observations {
                        guard let candidate = observation.topCandidates(1).first else { continue }
                        let bb = observation.boundingBox
                        let box = Bx(from: bb)
                        let item = RBx(key: candidate.string, box: box)
                        
                        boxes.append(item)
                    }
                    let data = boxes.map{ $0.toDict() }
                    
                    let results = CDVPluginResult(status: .ok, messageAs: ["text": recognizedStrings, "result": self.findTextTotal(boxes: boxes, keys: ["amount","total"]) ])
                    self.commandDelegate.send(results, callbackId: command.callbackId)
                }
                
                request.recognitionLevel = .accurate
                request.usesLanguageCorrection = true

                let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
                try? handler.perform([request])
                
            } catch {
                let errorRes = CDVPluginResult(status:.error, messageAs: error.localizedDescription)
                self.commandDelegate.send(errorRes, callbackId: command.callbackId)
            }
                
        })
    }

}
