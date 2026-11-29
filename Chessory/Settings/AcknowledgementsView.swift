import SwiftUI

struct AcknowledgementsView: View {
    var body: some View {
        Form {
            ForEach(Acknowledgement.all) { acknowledgement in
                Section(acknowledgement.name) {
                    Text(acknowledgement.credit)
                    Link(acknowledgement.license, destination: acknowledgement.licenseURL)
                    Link("Source", destination: acknowledgement.sourceURL)
                    if let notice = acknowledgement.notice {
                        Text(notice)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle("Acknowledgements")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct Acknowledgement: Identifiable {
    let name: String
    let credit: String
    let license: String
    let licenseURL: URL
    let sourceURL: URL
    var notice: String?

    var id: String { name }
}

private extension Acknowledgement {
    static let gpl = URL(string: "https://www.gnu.org/licenses/gpl-3.0.html")!

    static let all = [
        Acknowledgement(
            name: "Stockfish",
            credit: "Copyright (C) 2004-2026 The Stockfish developers. Chess engine and neural network used for analysis.",
            license: "GNU General Public License v3 or later",
            licenseURL: gpl,
            sourceURL: URL(string: "https://github.com/official-stockfish/Stockfish")!
        ),
        Acknowledgement(
            name: "Chess Pieces",
            credit: "Copyright © Cburnett. Piece set from Wikimedia Commons.",
            license: "BSD 3-Clause License",
            licenseURL: URL(string: "https://opensource.org/license/bsd-3-clause")!,
            sourceURL: URL(string: "https://commons.wikimedia.org/wiki/Category:SVG_chess_pieces")!,
            notice: """
            Redistribution and use in source and binary forms, with or without modification, are permitted provided that the following conditions are met:

            1. Redistributions of source code must retain the above copyright notice, this list of conditions and the following disclaimer.
            2. Redistributions in binary form must reproduce the above copyright notice, this list of conditions and the following disclaimer in the documentation and/or other materials provided with the distribution.
            3. Neither the name of the author nor the names of its contributors may be used to endorse or promote products derived from this software without specific prior written permission.

            THIS SOFTWARE IS PROVIDED BY THE AUTHOR AND CONTRIBUTORS "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE AUTHOR OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
            """
        ),
        Acknowledgement(
            name: "Classic Clock Sounds",
            credit: "Classic click, pause and time out sounds from the Chess.com iOS chess clock.",
            license: "Mozilla Public License 2.0",
            licenseURL: URL(string: "https://www.mozilla.org/MPL/2.0/")!,
            sourceURL: URL(string: "https://github.com/ChessCom/ios-chessclock")!
        ),
        Acknowledgement(
            name: "Opening Names",
            credit: "Opening names from the lichess.org chess openings database.",
            license: "CC0 1.0 Universal",
            licenseURL: URL(string: "https://creativecommons.org/publicdomain/zero/1.0/")!,
            sourceURL: URL(string: "https://github.com/lichess-org/chess-openings")!
        ),
        Acknowledgement(
            name: "WintrChess",
            credit: "Brilliant move and mate classification rules adapted from WintrChess.",
            license: "GNU General Public License v3",
            licenseURL: gpl,
            sourceURL: URL(string: "https://github.com/WintrCat/wintrchess")!
        ),
    ]
}

#Preview {
    NavigationStack {
        AcknowledgementsView()
    }
}
