//
//  YodeckHTMLBuilder.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/11/25.
//

import Foundation

/// Utility to generate styled HTML for Yodeck digital signage
struct YodeckHTMLBuilder {

    /// Generates a complete HTML document for a leaderboard table
    static func buildLeaderboardHTML(title: String, stats: [AthleteStat]) -> String {
        let rows = stats.map { stat in
            """
            <tr>
                <td class="rank-col">
                     <div class="avatar-placeholder">\(stat.name.prefix(1))</div>
                </td>
                <td class="name-col">\(stat.name)</td>
                <td class="value-col">
                    <div class="value">\(stat.value)</div>
                    \(stat.subValue != nil ? "<div class=\"sub-value\">\(stat.subValue!)</div>" : "")
                </td>
            </tr>
            """
        }.joined(separator: "\n")

        return """
            <!DOCTYPE html>
            <html>
            <head>
                <meta charset="UTF-8">
                <style>
                    body {
                        margin: 0;
                        padding: 0;
                        font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif;
                        background-color: #1a1a1a;
                        color: white;
                        height: 100vh;
                        display: flex;
                        justify-content: center;
                        align-items: center;
                        overflow: hidden;
                    }
                    .container {
                        width: 90%;
                        max-width: 1200px;
                        background: rgba(40, 40, 40, 0.9);
                        border-radius: 20px;
                        box-shadow: 0 10px 30px rgba(0,0,0,0.5);
                        padding: 40px;
                        backdrop-filter: blur(10px);
                    }
                    h1 {
                        text-align: center;
                        font-size: 3rem;
                        margin-bottom: 30px;
                        color: #4facfe;
                        text-transform: uppercase;
                        letter-spacing: 2px;
                        text-shadow: 0 2px 4px rgba(0,0,0,0.3);
                    }
                    table {
                        width: 100%;
                        border-collapse: collapse;
                        margin-top: 20px;
                    }
                    th, td {
                        padding: 20px;
                        text-align: left;
                        border-bottom: 1px solid rgba(255,255,255,0.1);
                    }
                    tr:last-child td {
                        border-bottom: none;
                    }
                    .rank-col {
                        width: 80px;
                        text-align: center;
                    }
                    .avatar-placeholder {
                        width: 50px;
                        height: 50px;
                        background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                        border-radius: 50%;
                        display: flex;
                        align-items: center;
                        justify-content: center;
                        font-weight: bold;
                        font-size: 1.5rem;
                    }
                    .name-col {
                        font-size: 2rem;
                        font-weight: 600;
                    }
                    .value-col {
                        text-align: right;
                    }
                    .value {
                        font-size: 2.2rem;
                        font-weight: 800;
                        color: #00f260;
                    }
                    .sub-value {
                        font-size: 1.2rem;
                        color: #888;
                        margin-top: 5px;
                    }
                    /* Animation */
                    tr {
                        opacity: 0;
                        animation: fadeIn 0.5s ease forwards;
                    }
                    @keyframes fadeIn {
                        from { opacity: 0; transform: translateY(20px); }
                        to { opacity: 1; transform: translateY(0); }
                    }
                    tr:nth-child(1) { animation-delay: 0.1s; }
                    tr:nth-child(2) { animation-delay: 0.2s; }
                    tr:nth-child(3) { animation-delay: 0.3s; }
                    tr:nth-child(4) { animation-delay: 0.4s; }
                    tr:nth-child(5) { animation-delay: 0.5s; }
                </style>
            </head>
            <body>
                <div class="container">
                    <h1>\(title)</h1>
                    <table>
                        \(rows)
                    </table>
                </div>
            </body>
            </html>
            """
    }
}
