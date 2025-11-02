//
//  CanvasView.swift
//  RealTimeCollab
//

import SwiftUI

// MARK: - Line model
struct Line: Identifiable {
    let id = UUID()
    var points: [CGPoint]
    var userID: String
    var color: Color
}

// MARK: - CanvasView
struct CanvasView: View {
    // MARK: State
    @State private var lines: [Line] = []                   // all committed lines (local + remote)
    @State private var currentLine = Line(points: [], userID: "", color: .blue) // local drawing
    @State private var currentColor: Color = .blue

    @State private var clientID = UUID().uuidString         // unique client ID

    @State private var remoteCurrentLine: [String: Line] = [:] // live lines from other users
    @State private var commitTimers: [String: DispatchWorkItem] = [:] // timers for live lines

    @StateObject private var socket = WebSocketManager.shared

    var body: some View {
        GeometryReader { _ in
            ZStack {
                Color.white.ignoresSafeArea()

                // Draw committed lines
                ForEach(lines) { line in
                    draw(line).stroke(line.color, lineWidth: 2)
                }

                // Draw remote live lines
                ForEach(Array(remoteCurrentLine.values)) { live in
                    draw(live).stroke(live.color, lineWidth: 2)
                }

                // Draw local current line
                draw(currentLine).stroke(currentColor, lineWidth: 2)
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        currentLine.points.append(value.location)
                        
                        // Send the current growing line
                        socket.send(line: currentLine)
                    }
                    .onEnded { _ in
                        // Send final commit just in case
                        lines.append(currentLine)
                        socket.send(line: currentLine)
                        currentLine = Line(points: [], userID: clientID, color: currentColor)
                    }
            )
            .toolbar {
                ToolbarItemGroup(placement: .automatic) {
                    Button("Undo") { undo() }
                    Button("Clear") { clear() }
                    Menu {
                        Button("Red") { changeColor(.red) }
                        Button("Blue") { changeColor(.blue) }
                        Button("Black") { changeColor(.black) }
                        Button("Purple") { changeColor(.purple) }
                    } label: {
                        Label("Color", systemImage: "paintpalette")
                    }
                }
            }
            .onAppear {
                // Receiver
                socket.onReceive = { incomingLine in
                    guard incomingLine.userID != clientID else { return }
                    let user = incomingLine.userID

                    // Update the user's live line
                    remoteCurrentLine[user] = incomingLine

                    // Optional: schedule commit if no new points arrive soon
                    if let prev = commitTimers[user] {
                        prev.cancel()
                        commitTimers[user] = nil
                    }

                    let work = DispatchWorkItem {
                        if let toCommit = remoteCurrentLine[user] {
                            lines.append(toCommit)           // Add to committed lines
                            remoteCurrentLine[user] = nil    // Clear live line
                        }
                        commitTimers[user] = nil
                    }
                    commitTimers[user] = work
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15, execute: work)
                }

                socket.connect()
            }
        }
    }

    // MARK: - Draw helper
    func draw(_ line: Line) -> Path {
        Path { path in
            guard let first = line.points.first else { return }

            if line.points.count == 1 {
                // Draw a tiny circle for a single point
                let rect = CGRect(x: first.x - 1, y: first.y - 1, width: 2, height: 2)
                path.addEllipse(in: rect)
            } else {
                path.move(to: first)
                for p in line.points.dropFirst() {
                    path.addLine(to: p)
                }
            }
        }
    }

    // MARK: - Toolbar actions
    func undo() {
        if !lines.isEmpty { _ = lines.removeLast() }
    }

    func clear() {
        lines.removeAll()
        remoteCurrentLine.removeAll()
    }

    func changeColor(_ color: Color) {
        currentColor = color
        currentLine.color = color
    }
}

// MARK: - Preview
#Preview {
    CanvasView()
        .frame(width: 600, height: 400)
}
