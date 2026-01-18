import Cocoa
import SceneKit

class Chess3DView: SCNView {
    var game = ChessGame()
    var ai: ChessAI?
    var pieceNodes: [[SCNNode?]] = Array(repeating: Array(repeating: nil, count: 8), count: 8)
    var boardNode: SCNNode!
    var highlightNode: SCNNode?
    var moveHistoryText: NSTextView?
    var statusLabel: NSTextField?
    
    override init(frame: CGRect) {
        super.init(frame: frame, options: nil)
        setupScene()
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupScene()
        setupUI()
    }
    
    func setupUI() {
        statusLabel = NSTextField(frame: NSRect(x: 10, y: frame.height - 40, width: 400, height: 30))
        statusLabel?.isEditable = false
        statusLabel?.isBordered = false
        statusLabel?.backgroundColor = NSColor(white: 0, alpha: 0.7)
        statusLabel?.textColor = .white
        statusLabel?.font = NSFont.boldSystemFont(ofSize: 18)
        statusLabel?.stringValue = "White's Turn"
        statusLabel?.alignment = .center
        statusLabel?.wantsLayer = true
        statusLabel?.layer?.cornerRadius = 8
        if let label = statusLabel {
            addSubview(label)
        }
        
        let historyWidth: CGFloat = 220
        let scrollView = NSScrollView(frame: NSRect(x: frame.width - historyWidth - 10, y: 10, width: historyWidth, height: frame.height - 100))
        scrollView.autoresizingMask = [.minXMargin, .height]
        scrollView.hasVerticalScroller = true
        scrollView.borderType = .noBorder
        scrollView.wantsLayer = true
        scrollView.layer?.cornerRadius = 10
        
        moveHistoryText = NSTextView(frame: scrollView.bounds)
        moveHistoryText?.isEditable = false
        moveHistoryText?.backgroundColor = NSColor(white: 0.05, alpha: 0.95)
        moveHistoryText?.textColor = NSColor(red: 0.9, green: 0.9, blue: 1.0, alpha: 1.0)
        moveHistoryText?.font = NSFont.monospacedSystemFont(ofSize: 13, weight: .medium)
        
        scrollView.documentView = moveHistoryText
        addSubview(scrollView)
        
        let aiButton = NSButton(frame: NSRect(x: 10, y: 10, width: 150, height: 35))
        aiButton.title = "Play vs AI"
        aiButton.bezelStyle = .rounded
        aiButton.font = NSFont.systemFont(ofSize: 14, weight: .semibold)
        aiButton.target = self
        aiButton.action = #selector(toggleAI)
        addSubview(aiButton)
        
        let newGameButton = NSButton(frame: NSRect(x: 170, y: 10, width: 150, height: 35))
        newGameButton.title = "New Game"
        newGameButton.bezelStyle = .rounded
        newGameButton.font = NSFont.systemFont(ofSize: 14, weight: .semibold)
        newGameButton.target = self
        newGameButton.action = #selector(newGame)
        addSubview(newGameButton)
    }
    
    @objc func toggleAI() {
        if ai == nil {
            let alert = NSAlert()
            alert.messageText = "Play Against AI"
            alert.informativeText = "Choose your difficulty level:"
            alert.addButton(withTitle: "Easy")
            alert.addButton(withTitle: "Medium")
            alert.addButton(withTitle: "Hard")
            alert.addButton(withTitle: "Cancel")
            
            let response = alert.runModal()
            
            var difficulty = 2
            if response == .alertFirstButtonReturn {
                difficulty = 1
            } else if response == .alertSecondButtonReturn {
                difficulty = 2
            } else if response == .alertThirdButtonReturn {
                difficulty = 3
            } else {
                return
            }
            
            game.playingAgainstAI = true
            game.aiColor = .black
            ai = ChessAI(color: .black, difficulty: difficulty)
            game.reset()
            updatePieces()
            updateStatus()
            updateMoveHistory()
        } else {
            ai = nil
            game.playingAgainstAI = false
            game.reset()
            updatePieces()
            updateStatus()
            updateMoveHistory()
        }
    }
    
    @objc func newGame() {
        game.reset()
        updatePieces()
        updateStatus()
        updateMoveHistory()
    }
    
    func setupScene() {
        let scene = SCNScene()
        self.scene = scene
        
        let cameraNode = SCNNode()
        cameraNode.camera = SCNCamera()
        cameraNode.position = SCNVector3(x: 3.5, y: 10, z: 12)
        cameraNode.look(at: SCNVector3(x: 3.5, y: 0, z: 3.5))
        scene.rootNode.addChildNode(cameraNode)
        
        let sunLight = SCNNode()
        sunLight.light = SCNLight()
        sunLight.light!.type = .directional
        sunLight.light!.color = NSColor(red: 1.0, green: 0.98, blue: 0.95, alpha: 1.0)
        sunLight.light!.intensity = 1000
        sunLight.position = SCNVector3(x: 10, y: 15, z: 10)
        sunLight.look(at: SCNVector3(x: 3.5, y: 0, z: 3.5))
        scene.rootNode.addChildNode(sunLight)
        
        let ambientLight = SCNNode()
        ambientLight.light = SCNLight()
        ambientLight.light!.type = .ambient
        ambientLight.light!.color = NSColor(white: 0.6, alpha: 1.0)
        scene.rootNode.addChildNode(ambientLight)
        
        createBoard()
        updatePieces()
        
        self.backgroundColor = NSColor(red: 0.92, green: 0.88, blue: 0.80, alpha: 1.0)
        self.allowsCameraControl = true
        self.antialiasingMode = .multisampling4X
    }
    
    func createBoard() {
        boardNode = SCNNode()
        
        let frame = SCNBox(width: 9, height: 0.5, length: 9, chamferRadius: 0.1)
        let frameNode = SCNNode(geometry: frame)
        frameNode.position = SCNVector3(x: 3.5, y: -0.25, z: 3.5)
        
        let frameMaterial = SCNMaterial()
        frameMaterial.diffuse.contents = NSColor(red: 0.3, green: 0.2, blue: 0.15, alpha: 1.0)
        frame.materials = [frameMaterial]
        
        boardNode.addChildNode(frameNode)
        
        for row in 0..<8 {
            for col in 0..<8 {
                let square = SCNBox(width: 0.95, height: 0.3, length: 0.95, chamferRadius: 0.02)
                let squareNode = SCNNode(geometry: square)
                
                let isLight = (row + col) % 2 == 0
                let material = SCNMaterial()
                
                if isLight {
                    material.diffuse.contents = NSColor(red: 0.88, green: 0.82, blue: 0.70, alpha: 1.0)
                } else {
                    material.diffuse.contents = NSColor(red: 0.40, green: 0.30, blue: 0.22, alpha: 1.0)
                }
                
                square.materials = [material]
                squareNode.position = SCNVector3(x: CGFloat(col), y: 0.15, z: CGFloat(row))
                boardNode.addChildNode(squareNode)
            }
        }
        
        scene?.rootNode.addChildNode(boardNode)
    }
    
    func createWoodMaterial(isLight: Bool) -> SCNMaterial {
        let material = SCNMaterial()
        if isLight {
            material.diffuse.contents = NSColor(red: 0.92, green: 0.88, blue: 0.75, alpha: 1.0)
        } else {
            material.diffuse.contents = NSColor(red: 0.15, green: 0.12, blue: 0.10, alpha: 1.0)
        }
        return material
    }
    
    func createPieceNode(piece: ChessPiece) -> SCNNode {
        let node = SCNNode()
        let material = createWoodMaterial(isLight: piece.color == .white)
        
        switch piece.type {
        case .pawn:
            let base = SCNCylinder(radius: 0.18, height: 0.15)
            let baseNode = SCNNode(geometry: base)
            baseNode.position = SCNVector3(0, 0.075, 0)
            base.materials = [material]
            
            let body = SCNCylinder(radius: 0.13, height: 0.6)
            let bodyNode = SCNNode(geometry: body)
            bodyNode.position = SCNVector3(0, 0.45, 0)
            body.materials = [material]
            
            let top = SCNSphere(radius: 0.16)
            let topNode = SCNNode(geometry: top)
            topNode.position = SCNVector3(0, 0.85, 0)
            top.materials = [material]
            
            node.addChildNode(baseNode)
            node.addChildNode(bodyNode)
            node.addChildNode(topNode)
            
        case .rook:
            let base = SCNCylinder(radius: 0.22, height: 0.2)
            let baseNode = SCNNode(geometry: base)
            baseNode.position = SCNVector3(0, 0.1, 0)
            base.materials = [material]
            
            let tower = SCNCylinder(radius: 0.2, height: 0.9)
            let towerNode = SCNNode(geometry: tower)
            towerNode.position = SCNVector3(0, 0.65, 0)
            tower.materials = [material]
            
            let platform = SCNCylinder(radius: 0.24, height: 0.12)
            let platformNode = SCNNode(geometry: platform)
            platformNode.position = SCNVector3(0, 1.16, 0)
            platform.materials = [material]
            
            let battlementPositions: [(CGFloat, CGFloat)] = [
                (0.18, 0), (-0.18, 0), (0, 0.18), (0, -0.18),
                (0.13, 0.13), (-0.13, 0.13), (0.13, -0.13), (-0.13, -0.13)
            ]
            
            for pos in battlementPositions {
                let battlement = SCNBox(width: 0.06, height: 0.2, length: 0.06, chamferRadius: 0.01)
                let battlementNode = SCNNode(geometry: battlement)
                battlementNode.position = SCNVector3(x: pos.0, y: 1.32, z: pos.1)
                battlement.materials = [material]
                node.addChildNode(battlementNode)
            }
            
            node.addChildNode(baseNode)
            node.addChildNode(towerNode)
            node.addChildNode(platformNode)
            
        case .knight:
            let base = SCNCylinder(radius: 0.2, height: 0.2)
            let baseNode = SCNNode(geometry: base)
            baseNode.position = SCNVector3(0, 0.1, 0)
            base.materials = [material]
            
            let pedestal = SCNCylinder(radius: 0.16, height: 0.3)
            let pedestalNode = SCNNode(geometry: pedestal)
            pedestalNode.position = SCNVector3(0, 0.35, 0)
            pedestal.materials = [material]
            
            let neckBottom = SCNSphere(radius: 0.14)
            let neckBottomNode = SCNNode(geometry: neckBottom)
            neckBottomNode.position = SCNVector3(0, 0.6, 0)
            neckBottomNode.scale = SCNVector3(x: 1.0, y: 1.4, z: 0.9)
            neckBottom.materials = [material]
            
            let neckMiddle = SCNSphere(radius: 0.13)
            let neckMiddleNode = SCNNode(geometry: neckMiddle)
            neckMiddleNode.position = SCNVector3(0, 0.9, 0.12)
            neckMiddleNode.scale = SCNVector3(x: 1.0, y: 1.2, z: 1.1)
            neckMiddle.materials = [material]
            
            let headMain = SCNSphere(radius: 0.18)
            let headMainNode = SCNNode(geometry: headMain)
            headMainNode.position = SCNVector3(0, 1.15, 0.28)
            headMainNode.scale = SCNVector3(x: 0.9, y: 1.0, z: 1.3)
            headMain.materials = [material]
            
            let forehead = SCNSphere(radius: 0.12)
            let foreheadNode = SCNNode(geometry: forehead)
            foreheadNode.position = SCNVector3(0, 1.25, 0.35)
            foreheadNode.scale = SCNVector3(x: 0.8, y: 0.9, z: 1.2)
            forehead.materials = [material]
            
            let muzzle = SCNSphere(radius: 0.11)
            let muzzleNode = SCNNode(geometry: muzzle)
            muzzleNode.position = SCNVector3(0, 1.08, 0.48)
            muzzleNode.scale = SCNVector3(x: 0.7, y: 0.8, z: 1.1)
            muzzle.materials = [material]
            
            let ear1 = SCNCone(topRadius: 0.01, bottomRadius: 0.05, height: 0.16)
            let ear1Node = SCNNode(geometry: ear1)
            ear1Node.position = SCNVector3(-0.07, 1.38, 0.25)
            ear1Node.eulerAngles = SCNVector3(x: -0.2, y: 0, z: -0.15)
            ear1.materials = [material]
            
            let ear2 = SCNCone(topRadius: 0.01, bottomRadius: 0.05, height: 0.16)
            let ear2Node = SCNNode(geometry: ear2)
            ear2Node.position = SCNVector3(0.07, 1.38, 0.25)
            ear2Node.eulerAngles = SCNVector3(x: -0.2, y: 0, z: 0.15)
            ear2.materials = [material]
            
            let eye1 = SCNSphere(radius: 0.03)
            let eye1Node = SCNNode(geometry: eye1)
            eye1Node.position = SCNVector3(-0.08, 1.2, 0.4)
            eye1.materials = [material]
            
            let eye2 = SCNSphere(radius: 0.03)
            let eye2Node = SCNNode(geometry: eye2)
            eye2Node.position = SCNVector3(0.08, 1.2, 0.4)
            eye2.materials = [material]
            
            node.addChildNode(baseNode)
            node.addChildNode(pedestalNode)
            node.addChildNode(neckBottomNode)
            node.addChildNode(neckMiddleNode)
            node.addChildNode(headMainNode)
            node.addChildNode(foreheadNode)
            node.addChildNode(muzzleNode)
            node.addChildNode(ear1Node)
            node.addChildNode(ear2Node)
            node.addChildNode(eye1Node)
            node.addChildNode(eye2Node)
            
        case .bishop:
            let base = SCNCylinder(radius: 0.2, height: 0.2)
            let baseNode = SCNNode(geometry: base)
            baseNode.position = SCNVector3(0, 0.1, 0)
            base.materials = [material]
            
            let bottom = SCNCone(topRadius: 0.16, bottomRadius: 0.19, height: 0.3)
            let bottomNode = SCNNode(geometry: bottom)
            bottomNode.position = SCNVector3(0, 0.35, 0)
            bottom.materials = [material]
            
            let body = SCNCone(topRadius: 0.08, bottomRadius: 0.16, height: 0.7)
            let bodyNode = SCNNode(geometry: body)
            bodyNode.position = SCNVector3(0, 0.85, 0)
            body.materials = [material]
            
            let sphere = SCNSphere(radius: 0.16)
            let sphereNode = SCNNode(geometry: sphere)
            sphereNode.position = SCNVector3(0, 1.32, 0)
            sphere.materials = [material]
            
            let tip = SCNCone(topRadius: 0.02, bottomRadius: 0.08, height: 0.25)
            let tipNode = SCNNode(geometry: tip)
            tipNode.position = SCNVector3(0, 1.58, 0)
            tip.materials = [material]
            
            let slit = SCNBox(width: 0.18, height: 0.06, length: 0.06, chamferRadius: 0.02)
            let slitNode = SCNNode(geometry: slit)
            slitNode.position = SCNVector3(0, 1.32, 0.13)
            slitNode.eulerAngles = SCNVector3(x: .pi / 4, y: 0, z: 0)
            slit.materials = [material]
            
            node.addChildNode(baseNode)
            node.addChildNode(bottomNode)
            node.addChildNode(bodyNode)
            node.addChildNode(sphereNode)
            node.addChildNode(tipNode)
            node.addChildNode(slitNode)
            
        case .queen:
            let base = SCNCylinder(radius: 0.24, height: 0.2)
            let baseNode = SCNNode(geometry: base)
            baseNode.position = SCNVector3(0, 0.1, 0)
            base.materials = [material]
            
            let body = SCNCone(topRadius: 0.18, bottomRadius: 0.22, height: 1.1)
            let bodyNode = SCNNode(geometry: body)
            bodyNode.position = SCNVector3(0, 0.75, 0)
            body.materials = [material]
            
            let neck = SCNCylinder(radius: 0.14, height: 0.2)
            let neckNode = SCNNode(geometry: neck)
            neckNode.position = SCNVector3(0, 1.4, 0)
            neck.materials = [material]
            
            let crownBase = SCNCylinder(radius: 0.22, height: 0.2)
            let crownBaseNode = SCNNode(geometry: crownBase)
            crownBaseNode.position = SCNVector3(0, 1.6, 0)
            crownBase.materials = [material]
            
            for i in 0..<8 {
                let point = SCNCone(topRadius: 0.03, bottomRadius: 0.06, height: 0.3)
                let pointNode = SCNNode(geometry: point)
                point.materials = [material]
                
                let angle = CGFloat(i) * .pi / 4
                let radius: CGFloat = 0.16
                pointNode.position = SCNVector3(
                    x: radius * cos(angle),
                    y: 0.25,
                    z: radius * sin(angle)
                )
                crownBaseNode.addChildNode(pointNode)
            }
            
            let gem = SCNSphere(radius: 0.12)
            let gemNode = SCNNode(geometry: gem)
            gemNode.position = SCNVector3(0, 0.45, 0)
            gem.materials = [material]
            crownBaseNode.addChildNode(gemNode)
            
            node.addChildNode(baseNode)
            node.addChildNode(bodyNode)
            node.addChildNode(neckNode)
            node.addChildNode(crownBaseNode)
            
        case .king:
            let base = SCNCylinder(radius: 0.24, height: 0.2)
            let baseNode = SCNNode(geometry: base)
            baseNode.position = SCNVector3(0, 0.1, 0)
            base.materials = [material]
            
            let body = SCNCone(topRadius: 0.2, bottomRadius: 0.22, height: 1.2)
            let bodyNode = SCNNode(geometry: body)
            bodyNode.position = SCNVector3(0, 0.8, 0)
            body.materials = [material]
            
            let neck = SCNCylinder(radius: 0.16, height: 0.2)
            let neckNode = SCNNode(geometry: neck)
            neckNode.position = SCNVector3(0, 1.5, 0)
            neck.materials = [material]
            
            let crownBase = SCNCylinder(radius: 0.23, height: 0.22)
            let crownBaseNode = SCNNode(geometry: crownBase)
            crownBaseNode.position = SCNVector3(0, 1.71, 0)
            crownBase.materials = [material]
            
            for i in 0..<6 {
                let point = SCNCone(topRadius: 0.03, bottomRadius: 0.06, height: 0.28)
                let pointNode = SCNNode(geometry: point)
                point.materials = [material]
                
                let angle = CGFloat(i) * .pi / 3
                let radius: CGFloat = 0.17
                pointNode.position = SCNVector3(
                    x: radius * cos(angle),
                    y: 0.25,
                    z: radius * sin(angle)
                )
                crownBaseNode.addChildNode(pointNode)
            }
            
            let crossH = SCNBox(width: 0.35, height: 0.06, length: 0.06, chamferRadius: 0.02)
            let crossHNode = SCNNode(geometry: crossH)
            crossHNode.position = SCNVector3(0, 0.48, 0)
            crossH.materials = [material]
            
            let crossV = SCNBox(width: 0.06, height: 0.4, length: 0.06, chamferRadius: 0.02)
            let crossVNode = SCNNode(geometry: crossV)
            crossVNode.position = SCNVector3(0, 0.48, 0)
            crossV.materials = [material]
            
            crownBaseNode.addChildNode(crossHNode)
            crownBaseNode.addChildNode(crossVNode)
            
            node.addChildNode(baseNode)
            node.addChildNode(bodyNode)
            node.addChildNode(neckNode)
            node.addChildNode(crownBaseNode)
        }
        
        return node
    }
    
    func updatePieces() {
        for row in 0..<8 {
            for col in 0..<8 {
                if let oldNode = pieceNodes[row][col] {
                    oldNode.removeFromParentNode()
                    pieceNodes[row][col] = nil
                }
            }
        }
        
        for row in 0..<8 {
            for col in 0..<8 {
                if let piece = game.board[row][col] {
                    let pieceNode = createPieceNode(piece: piece)
                    pieceNode.position = SCNVector3(x: CGFloat(col), y: 0.3, z: CGFloat(row))
                    scene?.rootNode.addChildNode(pieceNode)
                    pieceNodes[row][col] = pieceNode
                }
            }
        }
        
        updateHighlight()
    }
    
    func updateHighlight() {
        highlightNode?.removeFromParentNode()
        highlightNode = nil
        
        if let selected = game.selectedPiece {
            let highlight = SCNBox(width: 1.0, height: 0.05, length: 1.0, chamferRadius: 0.02)
            highlightNode = SCNNode(geometry: highlight)
            
            let material = SCNMaterial()
            material.diffuse.contents = NSColor(red: 1.0, green: 0.9, blue: 0.3, alpha: 0.7)
            material.emission.contents = NSColor(red: 1.0, green: 0.95, blue: 0.4, alpha: 0.5)
            highlight.materials = [material]
            
            highlightNode?.position = SCNVector3(x: CGFloat(selected.col), y: 0.025, z: CGFloat(selected.row))
            scene?.rootNode.addChildNode(highlightNode!)
        }
    }
    
    func updateStatus() {
        if game.gameOver {
            if game.isCheckmate {
                statusLabel?.stringValue = "\(game.winner == .white ? "White" : "Black") Wins by Checkmate!"
                statusLabel?.textColor = NSColor(red: 1.0, green: 0.84, blue: 0.0, alpha: 1.0)
            } else if game.isStalemate {
                statusLabel?.stringValue = "Draw by Stalemate"
                statusLabel?.textColor = NSColor(red: 0.7, green: 0.7, blue: 0.7, alpha: 1.0)
            }
        } else {
            let turn = game.currentTurn == .white ? "White" : "Black"
            let inCheck = game.isKingInCheck(color: game.currentTurn, board: game.board)
            
            if inCheck {
                statusLabel?.stringValue = "\(turn) in Check!"
                statusLabel?.textColor = NSColor(red: 1.0, green: 0.3, blue: 0.3, alpha: 1.0)
            } else {
                statusLabel?.stringValue = "\(turn)'s Turn"
                statusLabel?.textColor = .white
            }
        }
    }
    
    func updateMoveHistory() {
        var text = "MOVE HISTORY\n" + String(repeating: "=", count: 25) + "\n\n"
        
        if game.moveHistory.isEmpty {
            text += "  No moves yet\n"
        }
        
        for (index, move) in game.moveHistory.enumerated() {
            let moveNum = (index / 2) + 1
            if index % 2 == 0 {
                text += String(format: "%2d. ", moveNum)
            }
            text += "\(move.notation) "
            if index % 2 == 1 {
                text += "\n"
            }
        }
        
        moveHistoryText?.string = text
    }
    
    override func mouseDown(with event: NSEvent) {
        if game.gameOver {
            showGameOverDialog()
            return
        }
        
        if game.playingAgainstAI && game.currentTurn == game.aiColor {
            return
        }
        
        let location = event.locationInWindow
        let hitResults = self.hitTest(location, options: [:])
        
        if let hit = hitResults.first {
            let position = hit.worldCoordinates
            let col = Int(round(position.x))
            let row = Int(round(position.z))
            
            if row >= 0 && row < 8 && col >= 0 && col < 8 {
                let moved = game.selectSquare(row: row, col: col)
                updatePieces()
                updateStatus()
                
                if moved {
                    updateMoveHistory()
                    
                    if game.gameOver {
                        showGameOverDialog()
                    } else if game.playingAgainstAI && game.currentTurn == game.aiColor {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                            self.makeAIMove()
                        }
                    }
                }
            }
        }
    }
    
    func makeAIMove() {
        if let ai = ai {
            _ = ai.makeMove(game: game)
            updatePieces()
            updateStatus()
            updateMoveHistory()
            
            if game.gameOver {
                showGameOverDialog()
            }
        }
    }
    
    func showGameOverDialog() {
        let alert = NSAlert()
        alert.messageText = "Game Over!"
        
        if game.isCheckmate {
            alert.informativeText = "\(game.winner == .white ? "White" : "Black") wins by Checkmate!\n\nTotal moves: \(game.moveHistory.count)"
        } else if game.isStalemate {
            alert.informativeText = "The game ended in a Stalemate!\n\nTotal moves: \(game.moveHistory.count)"
        }
        
        alert.addButton(withTitle: "New Game")
        alert.addButton(withTitle: "Close")
        
        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            game.reset()
            updatePieces()
            updateStatus()
            updateMoveHistory()
        }
    }
    
    override var acceptsFirstResponder: Bool { return true }
}

