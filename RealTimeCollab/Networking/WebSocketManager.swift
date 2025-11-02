import Foundation
import SwiftUI
import Combine

final class WebSocketManager: ObservableObject {
    static let shared = WebSocketManager()
    
    private var webSocketTask: URLSessionWebSocketTask?
    
    // Callback for each received Line
    var onReceive: ((Line) -> Void)?
    
    private init() {}
    
    // MARK: - Connect
    func connect() {
        guard let url = URL(string: "ws://127.0.0.1:8080") else {
            print("Invalid WebSocket URL")
            return
        }
        webSocketTask = URLSession.shared.webSocketTask(with: url)
        webSocketTask?.resume()
        print("WebSocket attempting to connect to \(url)")
        
        receiveMessages()
    }
    
    // MARK: - Disconnect
    func disconnect() {
        webSocketTask?.cancel(with: .goingAway, reason: nil)
        print("WebSocket disconnected")
    }
    
    // MARK: - Send full line
    func send(line: Line) {
        print("Sending full line with \(line.points.count) points")
        let data: [String: Any] = [
            "userID": line.userID,
            "color": line.color.hexString,
            "points": line.points.map { ["x": $0.x, "y": $0.y] }
        ]
        sendJSON(data)
    }
    
    // MARK: - Send single point (live)
    func sendPoint(_ point: CGPoint, color: Color, userID: String) {
        print("Sending live point at \(point)")
        let data: [String: Any] = [
            "userID": userID,
            "color": color.hexString,
            "points": [["x": point.x, "y": point.y]]
        ]
        sendJSON(data)
    }
    
    // MARK: - Internal JSON sender
    private func sendJSON(_ data: [String: Any]) {
        guard let jsonData = try? JSONSerialization.data(withJSONObject: data),
              let jsonString = String(data: jsonData, encoding: .utf8),
              let task = webSocketTask else {
            print("Failed to encode JSON or no WebSocket task")
            return
        }
        
        task.send(.string(jsonString)) { error in
            if let error = error {
                print("WebSocket send error: \(error)")
            } else {
                print("Message sent")
            }
        }
    }
    
    // MARK: - Receive messages continuously
    private func receiveMessages() {
        webSocketTask?.receive { [weak self] result in
            switch result {
            case .success(let message):
                switch message {
                case .string(let text):
                    print("Received raw text: \(text)")
                    self?.handleReceived(text)
                case .data(let data):
                    if let text = String(data: data, encoding: .utf8) {
                        print("Received decoded text: \(text)")
                        self?.handleReceived(text)
                    } else {
                        print("Could not decode data as UTF-8 string")
                    }
                @unknown default:
                    print("Received unknown message type")
                }
                // keep listening
                self?.receiveMessages()
            case .failure(let error):
                print("WebSocket receive error: \(error)")
                // optional: try reconnect after a delay
            }
        }
    }
    
    // MARK: - Handle received messages
    private func handleReceived(_ text: String) {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let userID = json["userID"] as? String,
              let colorHex = json["color"] as? String,
              let pointArray = json["points"] as? [[String: Double]] else {
            print("Failed to parse JSON: \(text)")
            return
        }
        
        let color = Color(hex: colorHex)
        let points = pointArray.compactMap { dict -> CGPoint? in
            guard let x = dict["x"], let y = dict["y"] else { return nil }
            return CGPoint(x: x, y: y)
        }
        
        let line = Line(points: points, userID: userID, color: color)
        print("Dispatching line for userID: \(userID) with \(points.count) points")
        
        DispatchQueue.main.async { [weak self] in
            self?.onReceive?(line)
        }
    }
}
