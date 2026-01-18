
import Foundation

enum PieceType {
    case pawn, rook, knight, bishop, queen, king
    
    var value: Int {
        switch self {
        case .pawn: return 1
        case .knight: return 3
        case .bishop: return 3
        case .rook: return 5
        case .queen: return 9
        case .king: return 1000
        }
    }
}

enum PieceColor {
    case white, black
    
    var opposite: PieceColor {
        return self == .white ? .black : .white
    }
}

struct ChessPiece {
    let type: PieceType
    let color: PieceColor
    var hasMoved: Bool = false
    
    func canMove(from: (Int, Int), to: (Int, Int), board: [[ChessPiece?]]) -> Bool {
        let (fromRow, fromCol) = from
        let (toRow, toCol) = to
        
        if let targetPiece = board[toRow][toCol], targetPiece.color == color {
            return false
        }
        
        let rowDiff = toRow - fromRow
        let colDiff = toCol - fromCol
        
        switch type {
        case .pawn:
            let direction = color == .white ? -1 : 1
            if colDiff == 0 {
                if rowDiff == direction && board[toRow][toCol] == nil {
                    return true
                }
                if !hasMoved && rowDiff == direction * 2 && board[toRow][toCol] == nil && board[fromRow + direction][fromCol] == nil {
                    return true
                }
            }
            if abs(colDiff) == 1 && rowDiff == direction {
                if let targetPiece = board[toRow][toCol], targetPiece.color != color {
                    return true
                }
            }
            return false
            
        case .rook:
            if rowDiff == 0 || colDiff == 0 {
                return isPathClear(from: from, to: to, board: board)
            }
            return false
            
        case .knight:
            return (abs(rowDiff) == 2 && abs(colDiff) == 1) || (abs(rowDiff) == 1 && abs(colDiff) == 2)
            
        case .bishop:
            if abs(rowDiff) == abs(colDiff) {
                return isPathClear(from: from, to: to, board: board)
            }
            return false
            
        case .queen:
            if rowDiff == 0 || colDiff == 0 || abs(rowDiff) == abs(colDiff) {
                return isPathClear(from: from, to: to, board: board)
            }
            return false
            
        case .king:
            return abs(rowDiff) <= 1 && abs(colDiff) <= 1
        }
    }
    
    private func isPathClear(from: (Int, Int), to: (Int, Int), board: [[ChessPiece?]]) -> Bool {
        let (fromRow, fromCol) = from
        let (toRow, toCol) = to
        
        let rowStep = (toRow - fromRow).signum()
        let colStep = (toCol - fromCol).signum()
        
        var currentRow = fromRow + rowStep
        var currentCol = fromCol + colStep
        
        while currentRow != toRow || currentCol != toCol {
            if board[currentRow][currentCol] != nil {
                return false
            }
            currentRow += rowStep
            currentCol += colStep
        }
        
        return true
    }
}

struct ChessMove {
    let from: (row: Int, col: Int)
    let to: (row: Int, col: Int)
    let piece: ChessPiece
    let capturedPiece: ChessPiece?
    let moveNumber: Int
    
    var notation: String {
        let pieceSymbol: String
        switch piece.type {
        case .king: pieceSymbol = "K"
        case .queen: pieceSymbol = "Q"
        case .rook: pieceSymbol = "R"
        case .bishop: pieceSymbol = "B"
        case .knight: pieceSymbol = "N"
        case .pawn: pieceSymbol = ""
        }
        
        let files = ["a", "b", "c", "d", "e", "f", "g", "h"]
        let fromSquare = "\(files[from.col])\(8 - from.row)"
        let toSquare = "\(files[to.col])\(8 - to.row)"
        let capture = capturedPiece != nil ? "x" : "-"
        
        return "\(pieceSymbol)\(fromSquare)\(capture)\(toSquare)"
    }
}

class ChessGame {
    var board: [[ChessPiece?]]
    var currentTurn: PieceColor = .white
    var selectedPiece: (row: Int, col: Int)?
    var gameOver: Bool = false
    var winner: PieceColor?
    var isCheckmate: Bool = false
    var isStalemate: Bool = false
    var moveHistory: [ChessMove] = []
    var playingAgainstAI: Bool = false
    var aiColor: PieceColor = .black
    
    init() {
        board = Array(repeating: Array(repeating: nil, count: 8), count: 8)
        setupBoard()
    }
    
    private func setupBoard() {
        // Black pieces (top)
        board[0][0] = ChessPiece(type: .rook, color: .black)
        board[0][1] = ChessPiece(type: .knight, color: .black)
        board[0][2] = ChessPiece(type: .bishop, color: .black)
        board[0][3] = ChessPiece(type: .queen, color: .black)
        board[0][4] = ChessPiece(type: .king, color: .black)
        board[0][5] = ChessPiece(type: .bishop, color: .black)
        board[0][6] = ChessPiece(type: .knight, color: .black)
        board[0][7] = ChessPiece(type: .rook, color: .black)
        
        for col in 0..<8 {
            board[1][col] = ChessPiece(type: .pawn, color: .black)
        }
        
        // White pieces (bottom)
        board[7][0] = ChessPiece(type: .rook, color: .white)
        board[7][1] = ChessPiece(type: .knight, color: .white)
        board[7][2] = ChessPiece(type: .bishop, color: .white)
        board[7][3] = ChessPiece(type: .queen, color: .white)
        board[7][4] = ChessPiece(type: .king, color: .white)
        board[7][5] = ChessPiece(type: .bishop, color: .white)
        board[7][6] = ChessPiece(type: .knight, color: .white)
        board[7][7] = ChessPiece(type: .rook, color: .white)
        
        for col in 0..<8 {
            board[6][col] = ChessPiece(type: .pawn, color: .white)
        }
    }
    
    func selectSquare(row: Int, col: Int) -> Bool {
        if let selected = selectedPiece {
            if movePiece(from: selected, to: (row, col)) {
                selectedPiece = nil
                return true
            } else {
                selectedPiece = nil
            }
        }
        
        if let piece = board[row][col], piece.color == currentTurn {
            selectedPiece = (row, col)
            return true
        }
        
        return false
    }
    
    func movePiece(from: (Int, Int), to: (Int, Int)) -> Bool {
        let (fromRow, fromCol) = from
        let (toRow, toCol) = to
        
        guard var piece = board[fromRow][fromCol] else { return false }
        guard piece.color == currentTurn else { return false }
        guard piece.canMove(from: from, to: to, board: board) else { return false }
        
        // Simulate move to check if it puts own king in check
        let capturedPiece = board[toRow][toCol]
        var tempBoard = board
        tempBoard[toRow][toCol] = piece
        tempBoard[fromRow][fromCol] = nil
        
        if isKingInCheck(color: currentTurn, board: tempBoard) {
            return false
        }
        
        // Record the move
        let move = ChessMove(
            from: from,
            to: to,
            piece: piece,
            capturedPiece: capturedPiece,
            moveNumber: moveHistory.count + 1
        )
        moveHistory.append(move)
        
        // Execute the move
        piece.hasMoved = true
        board[toRow][toCol] = piece
        board[fromRow][fromCol] = nil
        
        // Switch turns
        currentTurn = currentTurn.opposite
        
        // Check for checkmate or stalemate
        checkGameStatus()
        
        return true
    }
    
    func isKingInCheck(color: PieceColor, board: [[ChessPiece?]]) -> Bool {
        // Find king position
        var kingPos: (Int, Int)?
        for row in 0..<8 {
            for col in 0..<8 {
                if let piece = board[row][col], piece.type == .king, piece.color == color {
                    kingPos = (row, col)
                    break
                }
            }
            if kingPos != nil { break }
        }
        
        guard let kingPosition = kingPos else { return false }
        
        // Check if any opponent piece can capture the king
        for row in 0..<8 {
            for col in 0..<8 {
                if let piece = board[row][col], piece.color != color {
                    if piece.canMove(from: (row, col), to: kingPosition, board: board) {
                        return true
                    }
                }
            }
        }
        
        return false
    }
    
    func hasLegalMoves(color: PieceColor) -> Bool {
        for fromRow in 0..<8 {
            for fromCol in 0..<8 {
                if let piece = board[fromRow][fromCol], piece.color == color {
                    for toRow in 0..<8 {
                        for toCol in 0..<8 {
                            if piece.canMove(from: (fromRow, fromCol), to: (toRow, toCol), board: board) {
                                // Simulate move
                                var tempBoard = board
                                tempBoard[toRow][toCol] = piece
                                tempBoard[fromRow][fromCol] = nil
                                
                                // Check if this move leaves king in check
                                if !isKingInCheck(color: color, board: tempBoard) {
                                    return true
                                }
                            }
                        }
                    }
                }
            }
        }
        return false
    }
    
    func checkGameStatus() {
        let inCheck = isKingInCheck(color: currentTurn, board: board)
        let hasLegal = hasLegalMoves(color: currentTurn)
        
        if !hasLegal {
            gameOver = true
            if inCheck {
                isCheckmate = true
                winner = currentTurn.opposite
            } else {
                isStalemate = true
            }
        }
    }
    
    func getAllLegalMoves(for color: PieceColor) -> [(from: (Int, Int), to: (Int, Int))] {
        var moves: [(from: (Int, Int), to: (Int, Int))] = []
        
        for fromRow in 0..<8 {
            for fromCol in 0..<8 {
                if let piece = board[fromRow][fromCol], piece.color == color {
                    for toRow in 0..<8 {
                        for toCol in 0..<8 {
                            if piece.canMove(from: (fromRow, fromCol), to: (toRow, toCol), board: board) {
                                var tempBoard = board
                                tempBoard[toRow][toCol] = piece
                                tempBoard[fromRow][fromCol] = nil
                                
                                if !isKingInCheck(color: color, board: tempBoard) {
                                    moves.append((from: (fromRow, fromCol), to: (toRow, toCol)))
                                }
                            }
                        }
                    }
                }
            }
        }
        
        return moves
    }
    
    func reset() {
        board = Array(repeating: Array(repeating: nil, count: 8), count: 8)
        setupBoard()
        currentTurn = .white
        selectedPiece = nil
        gameOver = false
        winner = nil
        isCheckmate = false
        isStalemate = false
        moveHistory = []
    }
}
