import Foundation

class ChessAI {
    let color: PieceColor
    let difficulty: Int // 1-3 (1=easy, 2=medium, 3=hard)
    
    init(color: PieceColor, difficulty: Int = 2) {
        self.color = color
        self.difficulty = difficulty
    }
    
    func makeMove(game: ChessGame) -> Bool {
        let depth = difficulty
        
        if let bestMove = findBestMove(game: game, depth: depth) {
            return game.movePiece(from: bestMove.from, to: bestMove.to)
        }
        
        return false
    }
    
    private func findBestMove(game: ChessGame, depth: Int) -> (from: (Int, Int), to: (Int, Int))? {
        let legalMoves = game.getAllLegalMoves(for: color)
        
        if legalMoves.isEmpty {
            return nil
        }
        
        // For easy difficulty, just pick a random move
        if difficulty == 1 {
            return legalMoves.randomElement()
        }
        
        var bestMove: (from: (Int, Int), to: (Int, Int))?
        var bestScore = Int.min
        
        for move in legalMoves {
            // Simulate the move
            var tempBoard = game.board
            let piece = tempBoard[move.from.0][move.from.1]!
            tempBoard[move.to.0][move.to.1] = piece
            tempBoard[move.from.0][move.from.1] = nil
            
            let score = minimax(board: tempBoard, depth: depth - 1, alpha: Int.min, beta: Int.max, isMaximizing: false, game: game)
            
            if score > bestScore {
                bestScore = score
                bestMove = move
            }
        }
        
        return bestMove
    }
    
    private func minimax(board: [[ChessPiece?]], depth: Int, alpha: Int, beta: Int, isMaximizing: Bool, game: ChessGame) -> Int {
        if depth == 0 {
            return evaluateBoard(board: board)
        }
        
        let currentColor = isMaximizing ? color : color.opposite
        
        // Check if game is over
        if game.isKingInCheck(color: currentColor, board: board) {
            if !hasAnyLegalMove(board: board, color: currentColor, game: game) {
                return isMaximizing ? -10000 : 10000
            }
        }
        
        var alpha = alpha
        var beta = beta
        
        if isMaximizing {
            var maxScore = Int.min
            
            for fromRow in 0..<8 {
                for fromCol in 0..<8 {
                    if let piece = board[fromRow][fromCol], piece.color == currentColor {
                        for toRow in 0..<8 {
                            for toCol in 0..<8 {
                                if piece.canMove(from: (fromRow, fromCol), to: (toRow, toCol), board: board) {
                                    var tempBoard = board
                                    tempBoard[toRow][toCol] = piece
                                    tempBoard[fromRow][fromCol] = nil
                                    
                                    if !game.isKingInCheck(color: currentColor, board: tempBoard) {
                                        let score = minimax(board: tempBoard, depth: depth - 1, alpha: alpha, beta: beta, isMaximizing: false, game: game)
                                        maxScore = max(maxScore, score)
                                        alpha = max(alpha, score)
                                        
                                        if beta <= alpha {
                                            return maxScore
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            
            return maxScore == Int.min ? 0 : maxScore
        } else {
            var minScore = Int.max
            
            for fromRow in 0..<8 {
                for fromCol in 0..<8 {
                    if let piece = board[fromRow][fromCol], piece.color == currentColor {
                        for toRow in 0..<8 {
                            for toCol in 0..<8 {
                                if piece.canMove(from: (fromRow, fromCol), to: (toRow, toCol), board: board) {
                                    var tempBoard = board
                                    tempBoard[toRow][toCol] = piece
                                    tempBoard[fromRow][fromCol] = nil
                                    
                                    if !game.isKingInCheck(color: currentColor, board: tempBoard) {
                                        let score = minimax(board: tempBoard, depth: depth - 1, alpha: alpha, beta: beta, isMaximizing: true, game: game)
                                        minScore = min(minScore, score)
                                        beta = min(beta, score)
                                        
                                        if beta <= alpha {
                                            return minScore
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            
            return minScore == Int.max ? 0 : minScore
        }
    }
    
    private func hasAnyLegalMove(board: [[ChessPiece?]], color: PieceColor, game: ChessGame) -> Bool {
        for fromRow in 0..<8 {
            for fromCol in 0..<8 {
                if let piece = board[fromRow][fromCol], piece.color == color {
                    for toRow in 0..<8 {
                        for toCol in 0..<8 {
                            if piece.canMove(from: (fromRow, fromCol), to: (toRow, toCol), board: board) {
                                var tempBoard = board
                                tempBoard[toRow][toCol] = piece
                                tempBoard[fromRow][fromCol] = nil
                                
                                if !game.isKingInCheck(color: color, board: tempBoard) {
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
    
    private func evaluateBoard(board: [[ChessPiece?]]) -> Int {
        var score = 0
        
        for row in 0..<8 {
            for col in 0..<8 {
                if let piece = board[row][col] {
                    let pieceValue = piece.type.value
                    let positionBonus = getPositionBonus(piece: piece, row: row, col: col)
                    
                    if piece.color == color {
                        score += pieceValue + positionBonus
                    } else {
                        score -= pieceValue + positionBonus
                    }
                }
            }
        }
        
        return score
    }
    
    private func getPositionBonus(piece: ChessPiece, row: Int, col: Int) -> Int {
        // Encourage pieces to move toward center
        let centerRow = 3.5
        let centerCol = 3.5
        let centerDistance = abs(Double(row) - centerRow) + abs(Double(col) - centerCol)
        var bonus = Int(10.0 - centerDistance)
        
        // Pawns get bonus for advancing
        if piece.type == .pawn {
            if piece.color == .white {
                bonus += (6 - row) * 2
            } else {
                bonus += (row - 1) * 2
            }
        }
        
        return bonus
    }
}
