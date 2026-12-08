<!-- Radhikas ERP AI Copilot (Powered by Google Gemini) -->
<div id="erp-ai-widget-container" class="erp-ai-widget-container">
    <!-- Floating Launcher Button -->
    <button type="button" id="erp-ai-fab-btn" class="erp-ai-fab-btn" title="AI Copilot (Alt + A)" aria-label="Open AI Assistant">
        <span class="erp-ai-fab-pulse"></span>
        <div class="erp-ai-fab-icon-wrap">
            <i class="ri-sparkling-2-fill erp-ai-icon-open"></i>
            <i class="ri-close-line erp-ai-icon-close"></i>
        </div>
        <span class="erp-ai-fab-label d-none d-md-inline-block">AI Copilot</span>
    </button>

    <!-- Floating Chat Window -->
    <div id="erp-ai-chat-window" class="erp-ai-chat-window" role="dialog" aria-modal="true" aria-labelledby="aiChatTitle">
        <!-- Header -->
        <div class="erp-ai-header">
            <div class="d-flex align-items-center gap-2">
                <div class="erp-ai-avatar">
                    <i class="ri-gemini-fill"></i>
                </div>
                <div>
                    <h6 class="erp-ai-title mb-0" id="aiChatTitle">Radhikas AI Copilot</h6>
                    <small class="erp-ai-sub text-muted">
                        <span class="erp-ai-status-dot"></span>
                        <span id="erp-ai-status-text">Gemini Flash • Ready</span>
                    </small>
                </div>
            </div>
            <div class="d-flex align-items-center gap-1">
                <button type="button" class="erp-ai-hdr-btn" id="erp-ai-key-btn" title="Configure Gemini API Key">
                    <i class="ri-key-2-line"></i>
                </button>
                <button type="button" class="erp-ai-hdr-btn" id="erp-ai-clear-btn" title="Clear Chat History">
                    <i class="ri-delete-bin-line"></i>
                </button>
                <button type="button" class="erp-ai-hdr-btn" id="erp-ai-close-btn" title="Close Chat">
                    <i class="ri-close-line"></i>
                </button>
            </div>
        </div>

        <!-- API Key Setup Banner (collapsible) -->
        <div id="erp-ai-key-drawer" class="erp-ai-key-drawer" style="display: none;">
            <div class="p-3 bg-light border-bottom">
                <div class="d-flex align-items-center justify-content-between mb-2">
                    <span class="fw-bold fs-12 text-dark"><i class="ri-shield-keyhole-line text-primary me-1"></i> Gemini API Key</span>
                    <a href="https://aistudio.google.com/app/apikey" target="_blank" class="fs-11 text-primary text-decoration-underline">
                        Get free key <i class="ri-external-link-line"></i>
                    </a>
                </div>
                <p class="fs-11 text-muted mb-2">Google AI Studio provides 1,500 free daily requests without requiring a credit card.</p>
                <div class="input-group input-group-sm">
                    <input type="password" id="erp-ai-key-input" class="form-control" placeholder="Paste AIzaSy... API key">
                    <button class="btn btn-primary" id="erp-ai-save-key-btn" type="button">Save</button>
                </div>
                <div id="erp-ai-key-msg" class="fs-11 mt-1"></div>
            </div>
        </div>

        <!-- Chat Body / Message List -->
        <div class="erp-ai-body" id="erp-ai-messages">
            <!-- Initial Welcome Hero -->
            <div class="erp-ai-welcome-hero text-center p-3" id="erp-ai-welcome">
                <div class="erp-ai-hero-icon mb-2">
                    <i class="ri-sparkling-fill"></i>
                </div>
                <h6 class="fw-bold mb-1">What can I do for you today?</h6>
                <p class="fs-12 text-muted mb-3">Ask me to place orders, record expenses, check stock, or look up customer dues in plain English or Bangla.</p>
                
                <div class="erp-ai-chips d-flex flex-wrap gap-1 justify-content-center">
                    <button type="button" class="erp-ai-chip" data-prompt="Give me an executive dashboard summary of our ERP">
                        <i class="ri-dashboard-2-line me-1"></i> Executive Briefing
                    </button>
                    <button type="button" class="erp-ai-chip" data-prompt="What is our total sales today?">
                        <i class="ri-bar-chart-2-line me-1"></i> Today's Sales
                    </button>
                    <button type="button" class="erp-ai-chip" data-prompt="Check stock for Ponir">
                        <i class="ri-archive-line me-1"></i> Ponir Stock
                    </button>
                    <button type="button" class="erp-ai-chip" data-prompt="Show financial balances for Cash, Bank, and Mobile Wallets">
                        <i class="ri-wallet-3-line me-1"></i> Financial Balances
                    </button>
                    <button type="button" class="erp-ai-chip" data-prompt="Create a database backup now">
                        <i class="ri-database-2-line me-1"></i> Backup Database
                    </button>
                    <button type="button" class="erp-ai-chip" data-prompt="Create an order for GOALA MILK PRODUCTS: 2kg Ponir at 480 taka, paid in cash, delivery by bus">
                        <i class="ri-shopping-cart-2-line me-1"></i> Place Order
                    </button>
                </div>
            </div>
        </div>

        <!-- Chat Input Footer -->
        <div class="erp-ai-footer">
            <!-- Voice Recording Overlay Bar -->
            <div id="erp-ai-voice-bar" class="erp-ai-voice-bar" style="display: none;">
                <div class="d-flex align-items-center justify-content-between w-100">
                    <div class="d-flex align-items-center gap-2">
                        <span class="erp-ai-voice-pulse-dot"></span>
                        <span id="erp-ai-voice-timer" class="fw-bold fs-12 text-danger">0:00</span>
                        <span id="erp-ai-voice-status" class="text-muted fs-11 text-truncate" style="max-width: 170px;">Listening... speak now</span>
                    </div>
                    <div class="d-flex align-items-center gap-1">
                        <button type="button" id="erp-ai-lang-btn" class="btn btn-xs btn-outline-secondary py-0 px-1 fs-10" title="Switch language (EN / বাংলা)">
                            <span id="erp-ai-lang-label">EN</span>
                        </button>
                        <button type="button" id="erp-ai-voice-cancel-btn" class="btn btn-xs btn-outline-danger py-0 px-1 fs-10" title="Cancel">
                            <i class="ri-close-line"></i>
                        </button>
                        <button type="button" id="erp-ai-voice-done-btn" class="btn btn-xs btn-success py-0 px-2 fs-10" title="Done & Send">
                            <i class="ri-check-line me-1"></i> Send
                        </button>
                    </div>
                </div>
            </div>

            <form id="erp-ai-form" class="erp-ai-input-form">
                <div class="erp-ai-input-wrapper">
                    <textarea id="erp-ai-input" class="erp-ai-textarea" rows="1" placeholder="Type a message or click mic to speak..." required></textarea>
                    
                    <!-- Microphone Voice Message Button -->
                    <button type="button" id="erp-ai-mic-btn" class="erp-ai-mic-btn" title="Voice Message (Click to speak)">
                        <i class="ri-mic-fill"></i>
                    </button>

                    <button type="submit" id="erp-ai-send-btn" class="erp-ai-send-btn" title="Send (Enter)">
                        <i class="ri-send-plane-2-fill"></i>
                    </button>
                </div>
                <div class="d-flex justify-content-between align-items-center mt-1 px-1">
                    <small class="text-muted fs-10">Press <strong>Enter</strong> to send • <i class="ri-mic-line text-primary"></i> Click mic for voice</small>
                    <small class="text-muted fs-10"><kbd>Alt + A</kbd></small>
                </div>
            </form>
        </div>
    </div>
</div>

<style>
/* Container */
.erp-ai-widget-container {
    position: fixed;
    bottom: 24px;
    right: 90px;
    z-index: 1055;
    font-family: inherit;
}

@media print {
    .erp-ai-widget-container { display: none !important; }
}

/* Floating Action Button (FAB) */
.erp-ai-fab-btn {
    position: relative;
    display: inline-flex;
    align-items: center;
    gap: 8px;
    height: 48px;
    padding: 0 16px;
    border-radius: 24px;
    border: none;
    background: linear-gradient(135deg, #1A73E8 0%, #8E24AA 60%, #EA4335 100%);
    color: #ffffff;
    cursor: pointer;
    box-shadow: 0 10px 25px -4px rgba(142, 36, 170, 0.45), 0 4px 10px -2px rgba(26, 115, 232, 0.3);
    transition: transform 0.25s cubic-bezier(0.34, 1.56, 0.64, 1), box-shadow 0.25s ease;
    z-index: 1056;
    outline: none;
}

.erp-ai-fab-btn:hover {
    transform: translateY(-2px) scale(1.03);
    box-shadow: 0 14px 30px -4px rgba(142, 36, 170, 0.6), 0 6px 14px -2px rgba(26, 115, 232, 0.4);
}

.erp-ai-fab-label {
    font-weight: 600;
    font-size: 13px;
    letter-spacing: 0.2px;
}

/* Subtle Pulse */
.erp-ai-fab-pulse {
    position: absolute;
    top: 0;
    left: 0;
    right: 0;
    bottom: 0;
    border-radius: 24px;
    pointer-events: none;
    animation: erp-ai-pulse-ring 3.5s infinite;
}

@keyframes erp-ai-pulse-ring {
    0% { box-shadow: 0 0 0 0 rgba(142, 36, 170, 0.5); }
    50% { box-shadow: 0 0 0 10px rgba(142, 36, 170, 0); }
    100% { box-shadow: 0 0 0 0 rgba(142, 36, 170, 0); }
}

.erp-ai-widget-container.active .erp-ai-fab-pulse { display: none; }

.erp-ai-fab-icon-wrap {
    position: relative;
    width: 20px;
    height: 20px;
    display: flex;
    align-items: center;
    justify-content: center;
}

.erp-ai-icon-open, .erp-ai-icon-close {
    position: absolute;
    font-size: 18px;
    transition: transform 0.25s ease, opacity 0.2s ease;
}

.erp-ai-icon-open { opacity: 1; transform: scale(1); }
.erp-ai-icon-close { opacity: 0; transform: scale(0.5); }

.erp-ai-widget-container.active .erp-ai-icon-open { opacity: 0; transform: scale(0.5); }
.erp-ai-widget-container.active .erp-ai-icon-close { opacity: 1; transform: scale(1); }

/* Chat Window */
.erp-ai-chat-window {
    position: absolute;
    bottom: 64px;
    right: 0;
    width: 400px;
    height: 580px;
    max-height: calc(100vh - 100px);
    background: #ffffff;
    border-radius: 18px;
    box-shadow: 0 20px 50px -10px rgba(15, 23, 42, 0.28), 0 0 0 1px rgba(15, 23, 42, 0.08);
    display: flex;
    flex-direction: column;
    overflow: hidden;
    z-index: 1056;
    visibility: hidden;
    opacity: 0;
    transform: translateY(14px) scale(0.96);
    transform-origin: bottom right;
    transition: opacity 0.22s cubic-bezier(0.16, 1, 0.3, 1), transform 0.22s cubic-bezier(0.16, 1, 0.3, 1), visibility 0.22s;
    pointer-events: none;
}

.erp-ai-widget-container.active .erp-ai-chat-window {
    visibility: visible;
    opacity: 1;
    transform: translateY(0) scale(1);
    pointer-events: auto;
}

/* Header */
.erp-ai-header {
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding: 12px 16px;
    background: linear-gradient(135deg, #1e293b 0%, #0f172a 100%);
    color: #ffffff;
}

.erp-ai-avatar {
    width: 32px;
    height: 32px;
    border-radius: 8px;
    background: linear-gradient(135deg, #1A73E8 0%, #8E24AA 100%);
    color: #ffffff;
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: 18px;
}

.erp-ai-title {
    font-size: 13.5px;
    font-weight: 700;
    letter-spacing: -0.2px;
    color: #ffffff;
}

.erp-ai-sub {
    font-size: 11px;
    display: flex;
    align-items: center;
    gap: 5px;
    color: #94a3b8 !important;
}

.erp-ai-status-dot {
    width: 7px;
    height: 7px;
    border-radius: 50%;
    background: #10b981;
    display: inline-block;
}

.erp-ai-hdr-btn {
    width: 28px;
    height: 28px;
    border-radius: 6px;
    border: none;
    background: rgba(255, 255, 255, 0.1);
    color: #e2e8f0;
    display: flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    font-size: 15px;
    transition: background 0.15s, color 0.15s;
}

.erp-ai-hdr-btn:hover {
    background: rgba(255, 255, 255, 0.22);
    color: #ffffff;
}

/* Chat Body */
.erp-ai-body {
    flex: 1;
    overflow-y: auto;
    padding: 16px;
    background: #f8fafc;
    display: flex;
    flex-direction: column;
    gap: 12px;
}

/* Hero & Chips */
.erp-ai-hero-icon {
    width: 48px;
    height: 48px;
    margin: 0 auto;
    border-radius: 50%;
    background: linear-gradient(135deg, rgba(26, 115, 232, 0.15), rgba(142, 36, 170, 0.15));
    color: #8E24AA;
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: 24px;
}

.erp-ai-chip {
    background: #ffffff;
    border: 1px solid #e2e8f0;
    border-radius: 16px;
    padding: 5px 10px;
    font-size: 11.5px;
    color: #334155;
    cursor: pointer;
    transition: all 0.15s ease;
    display: inline-flex;
    align-items: center;
}

.erp-ai-chip:hover {
    background: #f1f5f9;
    border-color: #cbd5e1;
    color: #1e293b;
    transform: translateY(-1px);
}

/* Message Bubbles */
.erp-ai-msg {
    display: flex;
    gap: 8px;
    max-width: 88%;
    animation: erp-ai-fade-in 0.2s ease;
}

@keyframes erp-ai-fade-in {
    from { opacity: 0; transform: translateY(6px); }
    to { opacity: 1; transform: translateY(0); }
}

.erp-ai-msg.user {
    align-self: flex-end;
    flex-direction: row-reverse;
}

.erp-ai-msg.assistant {
    align-self: flex-start;
}

.erp-ai-msg-avatar {
    width: 28px;
    height: 28px;
    border-radius: 50%;
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: 14px;
    flex-shrink: 0;
}

.erp-ai-msg.assistant .erp-ai-msg-avatar {
    background: linear-gradient(135deg, #1A73E8 0%, #8E24AA 100%);
    color: #ffffff;
}

.erp-ai-msg.user .erp-ai-msg-avatar {
    background: #64748b;
    color: #ffffff;
}

.erp-ai-msg-bubble {
    padding: 10px 14px;
    border-radius: 14px;
    font-size: 12.5px;
    line-height: 1.5;
    word-break: break-word;
}

.erp-ai-msg.user .erp-ai-msg-bubble {
    background: #2563eb;
    color: #ffffff;
    border-bottom-right-radius: 3px;
}

.erp-ai-msg.assistant .erp-ai-msg-bubble {
    background: #ffffff;
    color: #1e293b;
    border: 1px solid #e2e8f0;
    box-shadow: 0 1px 3px rgba(0, 0, 0, 0.05);
    border-bottom-left-radius: 3px;
}

.erp-ai-msg-bubble p:last-child { margin-bottom: 0; }

/* Rich Markdown Elements */
.erp-ai-table-wrap {
    overflow-x: auto;
    margin: 8px 0;
    border-radius: 6px;
    border: 1px solid #e2e8f0;
}
.erp-ai-msg-bubble table {
    width: 100%;
    font-size: 11px;
    margin: 0;
    border-collapse: collapse;
}
.erp-ai-msg-bubble th, .erp-ai-msg-bubble td {
    padding: 6px 9px;
    border: 1px solid #e2e8f0;
    vertical-align: middle;
}
.erp-ai-msg-bubble th {
    background: #f8fafc;
    font-weight: 600;
    color: #1e293b;
    white-space: nowrap;
}
.erp-ai-msg-bubble ul, .erp-ai-msg-bubble ol {
    margin: 6px 0;
    padding-left: 20px;
}
.erp-ai-msg-bubble li {
    margin-bottom: 3px;
}
.erp-ai-msg-bubble hr {
    margin: 8px 0;
    border: 0;
    border-top: 1px solid #e2e8f0;
}
.erp-ai-msg-bubble strong {
    font-weight: 600;
    color: inherit;
}
.erp-ai-msg.assistant .erp-ai-msg-bubble strong {
    color: #0f172a;
}
.erp-ai-msg-bubble pre {
    background: #f8fafc;
    border: 1px solid #e2e8f0;
    border-radius: 6px;
    padding: 8px 10px;
    margin: 6px 0;
    font-family: monospace;
    font-size: 11px;
    overflow-x: auto;
}

/* Action Execution Cards */
.erp-ai-action-card {
    background: #f0fdf4;
    border: 1px solid #bbf7d0;
    border-radius: 8px;
    padding: 8px 10px;
    margin-top: 8px;
    font-size: 11.5px;
    color: #166534;
}

/* Typing Indicator */
.erp-ai-typing {
    display: inline-flex;
    align-items: center;
    gap: 4px;
    padding: 8px 12px;
}

.erp-ai-dot {
    width: 6px;
    height: 6px;
    background: #94a3b8;
    border-radius: 50%;
    animation: erp-ai-blink 1.4s infinite both;
}

.erp-ai-dot:nth-child(1) { animation-delay: 0s; }
.erp-ai-dot:nth-child(2) { animation-delay: 0.2s; }
.erp-ai-dot:nth-child(3) { animation-delay: 0.4s; }

@keyframes erp-ai-blink {
    0%, 80%, 100% { opacity: 0.2; transform: scale(0.8); }
    40% { opacity: 1; transform: scale(1.1); }
}

/* Footer / Input */
.erp-ai-footer {
    padding: 10px 12px;
    background: #ffffff;
    border-top: 1px solid #e2e8f0;
}

.erp-ai-input-wrapper {
    position: relative;
    display: flex;
    align-items: flex-end;
    background: #f1f5f9;
    border: 1px solid #cbd5e1;
    border-radius: 12px;
    padding: 4px 8px;
    transition: border-color 0.15s, background 0.15s;
}

.erp-ai-input-wrapper:focus-within {
    border-color: #3b82f6;
    background: #ffffff;
}

.erp-ai-textarea {
    flex: 1;
    border: none;
    background: transparent;
    padding: 6px 8px;
    font-size: 13px;
    resize: none;
    outline: none;
    max-height: 100px;
    line-height: 1.4;
    color: #1e293b;
}

.erp-ai-send-btn {
    width: 32px;
    height: 32px;
    border-radius: 8px;
    border: none;
    background: #2563eb;
    color: #ffffff;
    display: flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    font-size: 15px;
    transition: background 0.15s;
    flex-shrink: 0;
    margin-bottom: 2px;
}

.erp-ai-send-btn:hover { background: #1d4ed8; }
.erp-ai-send-btn:disabled { background: #94a3b8; cursor: not-allowed; }

/* Voice Message Button */
.erp-ai-mic-btn {
    width: 32px;
    height: 32px;
    border-radius: 8px;
    border: none;
    background: transparent;
    color: #64748b;
    display: flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    font-size: 16px;
    transition: all 0.2s;
    flex-shrink: 0;
    margin-bottom: 2px;
    margin-right: 4px;
}
.erp-ai-mic-btn:hover {
    color: #2563eb;
    background: #e2e8f0;
}
.erp-ai-mic-btn.recording {
    color: #ffffff;
    background: #ef4444;
    animation: erp-ai-mic-pulse 1.2s infinite;
}
@keyframes erp-ai-mic-pulse {
    0% { box-shadow: 0 0 0 0 rgba(239, 68, 68, 0.7); }
    70% { box-shadow: 0 0 0 8px rgba(239, 68, 68, 0); }
    100% { box-shadow: 0 0 0 0 rgba(239, 68, 68, 0); }
}

/* Voice Bar Overlay */
.erp-ai-voice-bar {
    background: #fef2f2;
    border: 1px solid #fecaca;
    border-radius: 8px;
    padding: 6px 10px;
    margin-bottom: 6px;
    animation: erp-ai-slide-down 0.2s ease-out;
}
@keyframes erp-ai-slide-down {
    from { opacity: 0; transform: translateY(-6px); }
    to { opacity: 1; transform: translateY(0); }
}
.erp-ai-voice-pulse-dot {
    width: 8px;
    height: 8px;
    background: #ef4444;
    border-radius: 50%;
    display: inline-block;
    animation: erp-ai-blink 1s infinite alternate;
}

/* Voice Message Audio Player Bubble */
.erp-ai-voice-pill {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    background: rgba(255, 255, 255, 0.22);
    border: 1px solid rgba(255, 255, 255, 0.35);
    padding: 4px 10px;
    border-radius: 14px;
    font-size: 11px;
    cursor: pointer;
    margin-bottom: 6px;
    user-select: none;
    transition: all 0.2s;
    color: inherit;
}
.erp-ai-voice-pill:hover {
    background: rgba(255, 255, 255, 0.35);
}
.erp-ai-voice-pill.playing {
    background: rgba(255, 255, 255, 0.45);
    border-color: #ffffff;
    box-shadow: 0 0 6px rgba(255, 255, 255, 0.4);
}
.erp-ai-voice-wave {
    display: inline-flex;
    align-items: center;
    gap: 2px;
    height: 12px;
}
.erp-ai-voice-wave span {
    width: 2px;
    height: 40%;
    background: currentColor;
    border-radius: 1px;
    transition: height 0.2s;
}
.erp-ai-voice-pill.playing .erp-ai-voice-wave span {
    animation: erp-ai-wave 0.8s infinite ease-in-out;
}
.erp-ai-voice-pill.playing .erp-ai-voice-wave span:nth-child(2) { animation-delay: 0.15s; }
.erp-ai-voice-pill.playing .erp-ai-voice-wave span:nth-child(3) { animation-delay: 0.3s; }
.erp-ai-voice-pill.playing .erp-ai-voice-wave span:nth-child(4) { animation-delay: 0.45s; }
@keyframes erp-ai-wave {
    0%, 100% { height: 25%; }
    50% { height: 100%; }
}

/* Speak / TTS Button */
.erp-ai-speak-btn {
    font-size: 10.5px;
    text-decoration: none !important;
    display: inline-flex;
    align-items: center;
    gap: 3px;
    cursor: pointer;
    border: none;
    background: transparent;
}
.erp-ai-speak-btn:hover {
    color: #2563eb !important;
}
.erp-ai-speak-btn.speaking {
    color: #ef4444 !important;
    font-weight: 600;
}

/* Mobile */
@media (max-width: 576px) {
    .erp-ai-widget-container {
        bottom: 18px;
        right: 76px;
    }
    .erp-ai-chat-window {
        width: calc(100vw - 32px);
        right: -60px;
        bottom: 58px;
        height: 520px;
    }
}
</style>

<script>
(function() {
    function initAiChatWidget() {
        const container = document.getElementById('erp-ai-widget-container');
        const fabBtn = document.getElementById('erp-ai-fab-btn');
        const closeBtn = document.getElementById('erp-ai-close-btn');
        const clearBtn = document.getElementById('erp-ai-clear-btn');
        const keyBtn = document.getElementById('erp-ai-key-btn');
        const keyDrawer = document.getElementById('erp-ai-key-drawer');
        const keyInput = document.getElementById('erp-ai-key-input');
        const saveKeyBtn = document.getElementById('erp-ai-save-key-btn');
        const keyMsg = document.getElementById('erp-ai-key-msg');
        const chatWindow = document.getElementById('erp-ai-chat-window');
        const messagesContainer = document.getElementById('erp-ai-messages');
        const form = document.getElementById('erp-ai-form');
        const input = document.getElementById('erp-ai-input');
        const sendBtn = document.getElementById('erp-ai-send-btn');
        const statusText = document.getElementById('erp-ai-status-text');
        const micBtn = document.getElementById('erp-ai-mic-btn');
        const voiceBar = document.getElementById('erp-ai-voice-bar');
        const voiceTimer = document.getElementById('erp-ai-voice-timer');
        const voiceStatus = document.getElementById('erp-ai-voice-status');
        const langBtn = document.getElementById('erp-ai-lang-btn');
        const langLabel = document.getElementById('erp-ai-lang-label');
        const voiceCancelBtn = document.getElementById('erp-ai-voice-cancel-btn');
        const voiceDoneBtn = document.getElementById('erp-ai-voice-done-btn');

        if (!container || !fabBtn) return;

        let isConfigured = false;

        // Check status on load
        fetch('{{ route("ai.status") }}')
            .then(res => res.json())
            .then(data => {
                isConfigured = data.configured;
                if (!isConfigured) {
                    statusText.textContent = "API Key Needed";
                    keyDrawer.style.display = 'block';
                } else {
                    statusText.textContent = `${data.model} • Ready`;
                    if (data.masked_key) {
                        keyInput.placeholder = `Active key: ${data.masked_key}`;
                    }
                }
            })
            .catch(() => {});

        function toggleWindow() {
            const isActive = container.classList.toggle('active');
            sessionStorage.setItem('erp_ai_chat_open', isActive ? '1' : '0');
            if (isActive) {
                setTimeout(() => input.focus(), 250);
                messagesContainer.scrollTop = messagesContainer.scrollHeight;
            }
        }

        function closeWindow() {
            container.classList.remove('active');
            sessionStorage.setItem('erp_ai_chat_open', '0');
        }

        // Restore chat window if user had it open on previous page
        if (sessionStorage.getItem('erp_ai_chat_open') === '1') {
            container.classList.add('active');
        }

        fabBtn.addEventListener('click', toggleWindow);
        closeBtn.addEventListener('click', closeWindow);

        // Toggle Key Drawer
        keyBtn.addEventListener('click', () => {
            keyDrawer.style.display = keyDrawer.style.display === 'none' ? 'block' : 'none';
        });

        // Save Key
        saveKeyBtn.addEventListener('click', () => {
            const val = keyInput.value.trim();
            if (!val) {
                keyMsg.innerHTML = '<span class="text-danger">Please enter a valid key.</span>';
                return;
            }
            saveKeyBtn.disabled = true;
            saveKeyBtn.textContent = 'Saving...';
            keyMsg.textContent = '';

            fetch('{{ route("ai.key") }}', {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'X-CSRF-TOKEN': '{{ csrf_token() }}',
                    'Accept': 'application/json'
                },
                body: JSON.stringify({ api_key: val })
            })
            .then(res => res.json())
            .then(data => {
                saveKeyBtn.disabled = false;
                saveKeyBtn.textContent = 'Save';
                if (data.success) {
                    keyMsg.innerHTML = '<span class="text-success fw-bold"><i class="ri-check-line"></i> ' + data.message + '</span>';
                    isConfigured = true;
                    statusText.textContent = "Gemini Flash • Ready";
                    keyInput.value = '';
                    if (data.masked_key) keyInput.placeholder = `Active key: ${data.masked_key}`;
                    setTimeout(() => { keyDrawer.style.display = 'none'; }, 1800);
                } else {
                    keyMsg.innerHTML = '<span class="text-danger">' + (data.message || 'Failed') + '</span>';
                }
            })
            .catch(err => {
                saveKeyBtn.disabled = false;
                saveKeyBtn.textContent = 'Save';
                keyMsg.innerHTML = '<span class="text-danger">Error saving key.</span>';
            });
        });

        // Clear Chat
        clearBtn.addEventListener('click', () => {
            if (!confirm('Clear all conversation history?')) return;
            fetch('{{ route("ai.clear") }}', {
                method: 'POST',
                headers: { 
                    'X-CSRF-TOKEN': '{{ csrf_token() }}',
                    'Accept': 'application/json'
                }
            }).then(() => {
                messagesContainer.innerHTML = '';
                const welcome = document.getElementById('erp-ai-welcome');
                if (welcome) {
                    messagesContainer.appendChild(welcome);
                    welcome.style.display = 'block';
                }
            });
        });

        // Keyboard Shortcut: Alt + A
        document.addEventListener('keydown', (e) => {
            if (e.altKey && (e.key === 'a' || e.key === 'A')) {
                e.preventDefault();
                toggleWindow();
            } else if (e.key === 'Escape' && container.classList.contains('active')) {
                closeWindow();
            }
        });

        // Suggestion Chips
        document.addEventListener('click', (e) => {
            const chip = e.target.closest('.erp-ai-chip');
            if (chip && chip.dataset.prompt) {
                input.value = chip.dataset.prompt;
                form.dispatchEvent(new Event('submit'));
            }
        });

        // Auto-expand textarea
        input.addEventListener('input', function() {
            this.style.height = 'auto';
            this.style.height = (this.scrollHeight) + 'px';
        });

        // Send on Enter (Shift+Enter for newline)
        input.addEventListener('keydown', function(e) {
            if (e.key === 'Enter' && !e.shiftKey) {
                e.preventDefault();
                form.dispatchEvent(new Event('submit'));
            }
        });

        // Advanced Markdown parser for structured tables, lists, cards, and formatting
        function renderMarkdown(rawText) {
            if (!rawText) return '';

            let text = rawText.replace(/\r\n/g, '\n');

            // 1. Preserve code blocks
            const codeBlocks = [];
            text = text.replace(/```([a-zA-Z0-9_-]*)\n([\s\S]*?)```/g, function(match, lang, code) {
                const placeholder = `__CODE_BLOCK_${codeBlocks.length}__`;
                const escaped = code.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
                codeBlocks.push(`<pre class="bg-light p-2 rounded border small text-dark my-1 overflow-auto"><code>${escaped}</code></pre>`);
                return placeholder;
            });

            function formatInline(str) {
                if (!str) return '';
                let s = str
                    .replace(/&/g, '&amp;')
                    .replace(/</g, '&lt;')
                    .replace(/>/g, '&gt;');

                // Bold
                s = s.replace(/\*\*(.*?)\*\*/g, '<strong>$1</strong>');
                // Italic
                s = s.replace(/\*(.*?)\*/g, '<em>$1</em>');
                // Inline code
                s = s.replace(/`([^`]+)`/g, '<code class="bg-light px-1 py-0.5 rounded text-primary border small">$1</code>');
                // Links [text](url)
                s = s.replace(/\[([^\]]+)\]\(([^)]+)\)/g, '<a href="$2" class="text-primary fw-bold text-decoration-underline" target="_blank">$1</a>');

                return s;
            }

            const lines = text.split('\n');
            let out = [];
            let inTable = false;
            let tableRows = [];
            let inList = false;
            let listType = null;

            function flushTable() {
                if (!inTable) return;
                if (tableRows.length >= 2) {
                    let html = '<div class="erp-ai-table-wrap"><table class="table table-sm table-bordered mb-0">';
                    
                    // Parse header cells
                    const parseCells = (row) => {
                        let c = row.split('|').map(x => x.trim());
                        if (c.length > 1 && c[0] === '') c.shift();
                        if (c.length > 0 && c[c.length - 1] === '') c.pop();
                        return c;
                    };

                    const headerCells = parseCells(tableRows[0]);
                    html += '<thead class="table-light"><tr>';
                    headerCells.forEach(c => {
                        html += `<th>${formatInline(c)}</th>`;
                    });
                    html += '</tr></thead><tbody>';

                    // Parse data rows (skip index 1 which is separator like |:---|:---|)
                    for (let r = 2; r < tableRows.length; r++) {
                        const cells = parseCells(tableRows[r]);
                        html += '<tr>';
                        cells.forEach(c => {
                            html += `<td>${formatInline(c)}</td>`;
                        });
                        html += '</tr>';
                    }
                    html += '</tbody></table></div>';
                    out.push(html);
                } else {
                    tableRows.forEach(row => out.push(`<p class="mb-1">${formatInline(row)}</p>`));
                }
                tableRows = [];
                inTable = false;
            }

            function flushList() {
                if (!inList) return;
                out.push(listType === 'ol' ? '</ol>' : '</ul>');
                inList = false;
                listType = null;
            }

            for (let i = 0; i < lines.length; i++) {
                const line = lines[i];
                const trimmed = line.trim();

                // Markdown Table Row
                if (trimmed.startsWith('|') && trimmed.endsWith('|') && trimmed.length > 2) {
                    flushList();
                    inTable = true;
                    tableRows.push(trimmed);
                    continue;
                } else {
                    flushTable();
                }

                // Horizontal Rule
                if (/^(-{3,}|\*{3,}|_{3,})$/.test(trimmed)) {
                    flushList();
                    out.push('<hr class="my-2">');
                    continue;
                }

                // Headers
                if (/^###\s+/.test(trimmed)) {
                    flushList();
                    out.push(`<h6 class="fw-bold mt-2 mb-1 text-dark fs-12">${formatInline(trimmed.replace(/^###\s+/, ''))}</h6>`);
                    continue;
                }
                if (/^##\s+/.test(trimmed)) {
                    flushList();
                    out.push(`<h6 class="fw-bold mt-2 mb-1 text-primary fs-13">${formatInline(trimmed.replace(/^##\s+/, ''))}</h6>`);
                    continue;
                }
                if (/^#\s+/.test(trimmed)) {
                    flushList();
                    out.push(`<h5 class="fw-bold mt-2 mb-1 text-primary fs-14">${formatInline(trimmed.replace(/^#\s+/, ''))}</h5>`);
                    continue;
                }

                // Blockquotes
                if (/^>\s+/.test(trimmed)) {
                    flushList();
                    out.push(`<div class="p-2 my-1 border-start border-3 border-primary bg-light rounded-end fs-11">${formatInline(trimmed.replace(/^>\s+/, ''))}</div>`);
                    continue;
                }

                // Unordered Lists
                if (/^[-*•]\s+/.test(trimmed)) {
                    if (!inList || listType !== 'ul') {
                        flushList();
                        out.push('<ul class="mb-2 ps-3">');
                        inList = true;
                        listType = 'ul';
                    }
                    out.push(`<li>${formatInline(trimmed.replace(/^[-*•]\s+/, ''))}</li>`);
                    continue;
                }

                // Ordered Lists
                if (/^\d+\.\s+/.test(trimmed)) {
                    if (!inList || listType !== 'ol') {
                        flushList();
                        out.push('<ol class="mb-2 ps-3">');
                        inList = true;
                        listType = 'ol';
                    }
                    out.push(`<li>${formatInline(trimmed.replace(/^\d+\.\s+/, ''))}</li>`);
                    continue;
                }

                // Regular Text Line
                flushList();
                if (trimmed === '') {
                    out.push('<div class="my-1"></div>');
                } else {
                    out.push(`<p class="mb-1">${formatInline(line)}</p>`);
                }
            }

            flushTable();
            flushList();

            let finalHtml = out.join('');

            // Restore code blocks
            codeBlocks.forEach((cb, idx) => {
                finalHtml = finalHtml.replace(`__CODE_BLOCK_${idx}__`, cb);
            });

            return finalHtml;
        }

        // --- Text-to-Speech (TTS / Read Aloud) ---
        let currentUtterance = null;
        let currentSpeakingBtn = null;

        function stopSpeaking() {
            if ('speechSynthesis' in window) {
                window.speechSynthesis.cancel();
            }
            if (currentSpeakingBtn) {
                currentSpeakingBtn.classList.remove('speaking');
                currentSpeakingBtn.innerHTML = '<i class="ri-volume-up-line"></i> <span>Listen</span>';
                currentSpeakingBtn = null;
            }
            currentUtterance = null;
        }

        function cleanTextForSpeech(str) {
            if (!str) return '';
            return str
                .replace(/```[\s\S]*?```/g, ' [Code block omitted] ')
                .replace(/`([^`]+)`/g, '$1')
                .replace(/\[([^\]]+)\]\([^)]+\)/g, '$1')
                .replace(/(\*\*|__)(.*?)\1/g, '$2')
                .replace(/(\*|_)(.*?)\1/g, '$2')
                .replace(/^#{1,6}\s+/gm, '')
                .replace(/\|/g, ' ')
                .replace(/[-*•]\s+/g, '')
                .replace(/<[^>]*>/g, '')
                .replace(/\s+/g, ' ')
                .trim();
        }

        function speakAssistantMessage(text, btn) {
            if (!('speechSynthesis' in window)) {
                alert('Text-to-Speech is not supported in this browser.');
                return;
            }

            if (currentSpeakingBtn === btn) {
                stopSpeaking();
                return;
            }

            stopSpeaking();

            const plain = cleanTextForSpeech(text);
            if (!plain) return;

            const utterance = new SpeechSynthesisUtterance(plain);
            currentUtterance = utterance;
            currentSpeakingBtn = btn;

            // Automatically detect language: Bengali vs English
            const hasBangla = /[\u0980-\u09FF]/.test(plain);
            utterance.lang = hasBangla ? 'bn-BD' : 'en-US';
            utterance.rate = 1.0;
            utterance.pitch = 1.0;

            btn.classList.add('speaking');
            btn.innerHTML = '<i class="ri-stop-circle-line text-danger"></i> <span class="text-danger fw-semibold">Stop</span>';

            utterance.onend = function() {
                stopSpeaking();
            };

            utterance.onerror = function() {
                stopSpeaking();
            };

            window.speechSynthesis.speak(utterance);
        }

        // --- Voice Note Audio Playback ---
        let activeAudio = null;
        let activeAudioBtn = null;

        window.erpAiPlayVoice = function(btn, url) {
            if (!url) return;
            if (activeAudio) {
                activeAudio.pause();
                if (activeAudioBtn) {
                    activeAudioBtn.classList.remove('playing');
                    const icon = activeAudioBtn.querySelector('.voice-play-icon');
                    if (icon) icon.className = 'ri-play-fill voice-play-icon me-1';
                }
                if (activeAudio.src === url && !activeAudio.ended) {
                    activeAudio = null;
                    activeAudioBtn = null;
                    return;
                }
            }

            const audio = new Audio(url);
            activeAudio = audio;
            activeAudioBtn = btn;
            btn.classList.add('playing');
            const icon = btn.querySelector('.voice-play-icon');
            if (icon) icon.className = 'ri-pause-fill voice-play-icon me-1';

            audio.onended = function() {
                btn.classList.remove('playing');
                if (icon) icon.className = 'ri-play-fill voice-play-icon me-1';
                activeAudio = null;
                activeAudioBtn = null;
            };

            audio.onerror = function() {
                btn.classList.remove('playing');
                if (icon) icon.className = 'ri-play-fill voice-play-icon me-1';
                activeAudio = null;
                activeAudioBtn = null;
            };

            audio.play().catch(() => {
                btn.classList.remove('playing');
                if (icon) icon.className = 'ri-play-fill voice-play-icon me-1';
            });
        };

        function appendMessage(role, text, actions, shouldScroll = true, voiceAudioUrl = null, voiceDuration = null) {
            const welcome = document.getElementById('erp-ai-welcome');
            if (welcome) welcome.style.display = 'none';

            const msgDiv = document.createElement('div');
            msgDiv.className = `erp-ai-msg ${role}`;

            const iconClass = role === 'user' ? 'ri-user-3-fill' : 'ri-gemini-fill';
            
            let actionHtml = '';
            if (actions && actions.length > 0) {
                actions.forEach(act => {
                    const res = act.result || {};
                    if (res.invoice_no) {
                        actionHtml += `<div class="erp-ai-action-card">
                            <i class="ri-checkbox-circle-fill text-success me-1"></i>
                            <strong>Sale Created:</strong> <a href="${res.view_url}" target="_blank" class="fw-bold text-success">${res.invoice_no}</a>
                            (৳${res.total.toLocaleString()} • Customer: ${res.customer})
                        </div>`;
                    } else if (res.voucher_no && act.tool === 'create_expense') {
                        actionHtml += `<div class="erp-ai-action-card">
                            <i class="ri-checkbox-circle-fill text-success me-1"></i>
                            <strong>Expense Logged:</strong> ${res.category} (৳${res.amount.toLocaleString()} • ${res.voucher_no})
                        </div>`;
                    } else if (res.voucher_no && act.tool === 'record_customer_payment') {
                        actionHtml += `<div class="erp-ai-action-card">
                            <i class="ri-checkbox-circle-fill text-success me-1"></i>
                            <strong>Payment Received:</strong> ৳${res.amount_paid.toLocaleString()} from ${res.customer} (Due Settled: ৳${res.due_settled.toLocaleString()})
                        </div>`;
                    } else if (res.purchase_no) {
                        actionHtml += `<div class="erp-ai-action-card">
                            <i class="ri-checkbox-circle-fill text-success me-1"></i>
                            <strong>Purchase Created:</strong> <a href="${res.view_url}" target="_blank" class="fw-bold text-success">${res.purchase_no}</a>
                            (৳${res.total_amount.toLocaleString()} • Supplier: ${res.supplier})
                        </div>`;
                    } else if (act.tool === 'create_customer' && res.customer_id) {
                        actionHtml += `<div class="erp-ai-action-card">
                            <i class="ri-user-add-fill text-success me-1"></i>
                            <strong>Customer Registered:</strong> <a href="${res.view_url}" target="_blank" class="fw-bold text-success">${res.name}</a>
                            (${res.phone} • ${res.customer_type})
                        </div>`;
                    } else if (act.tool === 'create_supplier' && res.supplier_id) {
                        actionHtml += `<div class="erp-ai-action-card">
                            <i class="ri-truck-fill text-success me-1"></i>
                            <strong>Supplier Registered:</strong> <a href="${res.view_url}" target="_blank" class="fw-bold text-success">${res.name}</a>
                            (${res.phone})
                        </div>`;
                    } else if (act.tool === 'record_supplier_payment' && res.voucher_no) {
                        actionHtml += `<div class="erp-ai-action-card">
                            <i class="ri-checkbox-circle-fill text-success me-1"></i>
                            <strong>Supplier Paid:</strong> ৳${res.amount_paid.toLocaleString()} to ${res.supplier} (${res.payment_method})
                        </div>`;
                    } else if (act.tool === 'create_balance_transfer' && res.transfer_no) {
                        actionHtml += `<div class="erp-ai-action-card">
                            <i class="ri-swap-box-fill text-success me-1"></i>
                            <strong>Fund Transfer:</strong> ৳${res.amount.toLocaleString()} from ${res.from_account} ➔ ${res.to_account} (${res.transfer_no})
                        </div>`;
                    } else if (act.tool === 'create_stock_transfer' && res.transfer_no) {
                        actionHtml += `<div class="erp-ai-action-card">
                            <i class="ri-git-branch-fill text-success me-1"></i>
                            <strong>Stock Transfer:</strong> <a href="${res.view_url}" target="_blank" class="fw-bold text-success">${res.transfer_no}</a>
                            from ${res.from_warehouse} ➔ ${res.to_warehouse}
                        </div>`;
                    } else if (act.tool === 'create_stock_adjustment' && res.adjustment_id) {
                        actionHtml += `<div class="erp-ai-action-card">
                            <i class="ri-scales-3-fill text-success me-1"></i>
                            <strong>Stock Adjusted:</strong> ${res.type} ${res.qty} of ${res.product} (${res.reason})
                        </div>`;
                    } else if (act.tool === 'pay_employee_salary' && res.employee) {
                        actionHtml += `<div class="erp-ai-action-card">
                            <i class="ri-bank-card-fill text-success me-1"></i>
                            <strong>Salary Paid:</strong> ৳${res.amount.toLocaleString()} to ${res.employee} for ${res.payment_month} (${res.paid_from})
                        </div>`;
                    } else if (act.tool === 'create_database_backup' && res.filename) {
                        actionHtml += `<div class="erp-ai-action-card">
                            <i class="ri-database-2-fill text-success me-1"></i>
                            <strong>Database Backup:</strong> <a href="${res.view_url}" target="_blank" class="fw-bold text-success">${res.filename}</a> (${res.size})
                        </div>`;
                    }
                });
            }

            let voicePillHtml = '';
            if (voiceAudioUrl) {
                voicePillHtml = `
                    <div class="erp-ai-voice-pill mb-1" onclick="erpAiPlayVoice(this, '${voiceAudioUrl}')" title="Play voice recording">
                        <i class="ri-play-fill voice-play-icon me-1"></i>
                        <span class="erp-ai-voice-wave"><span></span><span></span><span></span><span></span></span>
                        <span class="ms-1 fw-bold fs-11">${voiceDuration || 'Voice Note'}</span>
                    </div>
                `;
            }

            let assistantFooter = '';
            if (role === 'assistant') {
                assistantFooter = `
                    <div class="d-flex align-items-center justify-content-between mt-2 pt-1 border-top border-light-subtle">
                        <button type="button" class="erp-ai-speak-btn text-muted" title="Listen to response (Read aloud)">
                            <i class="ri-volume-up-line"></i> <span>Listen</span>
                        </button>
                        <small class="text-muted fs-10">${new Date().toLocaleTimeString([], {hour: '2-digit', minute:'2-digit'})}</small>
                    </div>
                `;
            }

            msgDiv.innerHTML = `
                <div class="erp-ai-msg-avatar">
                    <i class="${iconClass}"></i>
                </div>
                <div class="erp-ai-msg-bubble">
                    ${voicePillHtml}
                    ${renderMarkdown(text)}
                    ${actionHtml}
                    ${assistantFooter}
                </div>
            `;

            if (role === 'assistant') {
                const speakBtn = msgDiv.querySelector('.erp-ai-speak-btn');
                if (speakBtn) {
                    speakBtn.addEventListener('click', function(e) {
                        e.preventDefault();
                        speakAssistantMessage(text, this);
                    });
                }
            }

            messagesContainer.appendChild(msgDiv);
            if (shouldScroll) {
                messagesContainer.scrollTop = messagesContainer.scrollHeight;
            }
        }

        // Load persisted conversation history for current logged-in user
        function loadHistory() {
            fetch('{{ route("ai.messages") }}')
                .then(res => res.json())
                .then(data => {
                    if (data.success && Array.isArray(data.messages) && data.messages.length > 0) {
                        const welcome = document.getElementById('erp-ai-welcome');
                        if (welcome) welcome.style.display = 'none';

                        data.messages.forEach(msg => {
                            appendMessage(msg.role, msg.message, msg.actions_taken, false);
                        });
                        messagesContainer.scrollTop = messagesContainer.scrollHeight;
                    }
                })
                .catch(() => {});
        }
        loadHistory();

        function showTyping() {
            const typingDiv = document.createElement('div');
            typingDiv.id = 'erp-ai-typing-indicator';
            typingDiv.className = 'erp-ai-msg assistant';
            typingDiv.innerHTML = `
                <div class="erp-ai-msg-avatar">
                    <i class="ri-gemini-fill"></i>
                </div>
                <div class="erp-ai-msg-bubble erp-ai-typing">
                    <span class="erp-ai-dot"></span>
                    <span class="erp-ai-dot"></span>
                    <span class="erp-ai-dot"></span>
                </div>
            `;
            messagesContainer.appendChild(typingDiv);
            messagesContainer.scrollTop = messagesContainer.scrollHeight;
        }

        function hideTyping() {
            const el = document.getElementById('erp-ai-typing-indicator');
            if (el) el.remove();
        }

        // --- Core Message Submission Handler ---
        function submitChatMessage(message, voiceAudioUrl = null, voiceDuration = null) {
            if (!message) return;

            appendMessage('user', message, null, true, voiceAudioUrl, voiceDuration);
            input.value = '';
            input.style.height = 'auto';
            input.disabled = true;
            sendBtn.disabled = true;
            if (micBtn) micBtn.disabled = true;
            showTyping();

            fetch('{{ route("ai.chat") }}', {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'X-CSRF-TOKEN': '{{ csrf_token() }}',
                    'Accept': 'application/json'
                },
                body: JSON.stringify({ message: message })
            })
            .then(res => res.json())
            .then(data => {
                hideTyping();
                input.disabled = false;
                sendBtn.disabled = false;
                if (micBtn) micBtn.disabled = false;
                input.focus();

                if (data.success) {
                    appendMessage('assistant', data.response, data.actions_taken);
                } else {
                    if (data.configured === false) {
                        keyDrawer.style.display = 'block';
                    }
                    appendMessage('assistant', `⚠️ ${data.message || 'An error occurred while communicating with Gemini.'}`);
                }
            })
            .catch(err => {
                hideTyping();
                input.disabled = false;
                sendBtn.disabled = false;
                if (micBtn) micBtn.disabled = false;
                input.focus();
                appendMessage('assistant', `⚠️ Network error: ${err.message || 'Could not reach server'}`);
            });
        }

        // --- Voice Recording & Speech Recognition ---
        const SpeechRecognition = window.SpeechRecognition || window.webkitSpeechRecognition;
        let recognition = null;
        let mediaRecorder = null;
        let audioStream = null;
        let audioChunks = [];
        let isRecording = false;
        let recordSeconds = 0;
        let recordTimerInterval = null;
        let speechLang = 'en-US'; // 'en-US' or 'bn-BD'
        let fullTranscribedText = '';

        // Language toggle (EN / বাংলা)
        if (langBtn) {
            langBtn.addEventListener('click', function(e) {
                e.preventDefault();
                speechLang = speechLang === 'en-US' ? 'bn-BD' : 'en-US';
                if (langLabel) langLabel.textContent = speechLang === 'en-US' ? 'EN' : 'বাং';
                if (isRecording) {
                    voiceStatus.textContent = speechLang === 'bn-BD' ? 'বাংলা শুনছি... বলুন' : 'Listening English... speak';
                    if (recognition) {
                        try { recognition.stop(); } catch(err) {}
                    }
                }
            });
        }

        function startVoiceRecording() {
            if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) {
                alert('Audio recording is not supported in this browser or context.');
                return;
            }

            navigator.mediaDevices.getUserMedia({ audio: true })
                .then(stream => {
                    audioStream = stream;
                    audioChunks = [];
                    isRecording = true;
                    recordSeconds = 0;
                    fullTranscribedText = input.value.trim();
                    if (fullTranscribedText) fullTranscribedText += ' ';

                    voiceBar.style.display = 'block';
                    micBtn.classList.add('recording');
                    micBtn.innerHTML = '<i class="ri-stop-fill"></i>';
                    micBtn.title = 'Stop and send voice message';
                    voiceTimer.textContent = '0:00';
                    voiceStatus.textContent = speechLang === 'bn-BD' ? 'বাংলা শুনছি... বলুন' : 'Listening... speak now';

                    // Timer interval
                    if (recordTimerInterval) clearInterval(recordTimerInterval);
                    recordTimerInterval = setInterval(() => {
                        recordSeconds++;
                        const m = Math.floor(recordSeconds / 60);
                        const s = (recordSeconds % 60).toString().padStart(2, '0');
                        voiceTimer.textContent = `${m}:${s}`;
                    }, 1000);

                    // MediaRecorder for raw audio capture
                    try {
                        mediaRecorder = new MediaRecorder(stream);
                        mediaRecorder.ondataavailable = (e) => {
                            if (e.data && e.data.size > 0) audioChunks.push(e.data);
                        };
                        mediaRecorder.start();
                    } catch(err) {
                        console.warn('MediaRecorder init error:', err);
                    }

                    // Speech Recognition (Live Speech-to-Text)
                    if (SpeechRecognition) {
                        recognition = new SpeechRecognition();
                        recognition.continuous = true;
                        recognition.interimResults = true;
                        recognition.lang = speechLang;

                        recognition.onresult = (event) => {
                            let interim = '';
                            let finalBlock = '';
                            for (let i = event.resultIndex; i < event.results.length; ++i) {
                                if (event.results[i].isFinal) {
                                    finalBlock += event.results[i][0].transcript + ' ';
                                } else {
                                    interim += event.results[i][0].transcript;
                                }
                            }
                            if (finalBlock) {
                                fullTranscribedText += finalBlock;
                            }
                            const combined = (fullTranscribedText + interim).trim();
                            if (combined) {
                                input.value = combined;
                                voiceStatus.textContent = combined;
                                input.style.height = 'auto';
                                input.style.height = (input.scrollHeight) + 'px';
                            }
                        };

                        recognition.onerror = (e) => {
                            if (e.error !== 'no-speech') {
                                console.warn('Speech recognition warning:', e.error);
                            }
                        };

                        recognition.onend = () => {
                            if (isRecording) {
                                try {
                                    recognition.lang = speechLang;
                                    recognition.start();
                                } catch(err) {}
                            }
                        };

                        try {
                            recognition.start();
                        } catch(err) {
                            console.warn('SpeechRecognition start failed:', err);
                        }
                    } else {
                        voiceStatus.textContent = 'Recording voice note...';
                    }
                })
                .catch(err => {
                    console.error('Microphone error:', err);
                    alert('Could not access microphone. Please allow microphone permission in your browser.');
                });
        }

        function stopVoiceRecording(shouldSend = false) {
            if (!isRecording) return;
            isRecording = false;

            if (recordTimerInterval) {
                clearInterval(recordTimerInterval);
                recordTimerInterval = null;
            }

            voiceBar.style.display = 'none';
            micBtn.classList.remove('recording');
            micBtn.innerHTML = '<i class="ri-mic-fill"></i>';
            micBtn.title = 'Voice Message (Click to speak)';

            if (recognition) {
                recognition.onend = null;
                try { recognition.stop(); } catch(err) {}
                recognition = null;
            }

            const recordedDuration = voiceTimer.textContent;

            if (mediaRecorder && mediaRecorder.state !== 'inactive') {
                mediaRecorder.onstop = () => {
                    let audioUrl = null;
                    if (audioChunks.length > 0) {
                        const audioBlob = new Blob(audioChunks, { type: 'audio/webm;codecs=opus' });
                        audioUrl = URL.createObjectURL(audioBlob);
                    }
                    if (audioStream) {
                        audioStream.getTracks().forEach(t => t.stop());
                        audioStream = null;
                    }
                    if (shouldSend) {
                        const text = input.value.trim();
                        const messageToSend = text || (speechLang === 'bn-BD' ? 'ভয়েস বার্তা' : 'Voice message');
                        submitChatMessage(messageToSend, audioUrl, recordedDuration);
                    }
                };
                try { mediaRecorder.stop(); } catch(err) {}
            } else {
                if (audioStream) {
                    audioStream.getTracks().forEach(t => t.stop());
                    audioStream = null;
                }
                if (shouldSend) {
                    const text = input.value.trim();
                    if (text) {
                        submitChatMessage(text, null, recordedDuration);
                    }
                }
            }
        }

        // Voice button events
        if (micBtn) {
            micBtn.addEventListener('click', function(e) {
                e.preventDefault();
                if (isRecording) {
                    stopVoiceRecording(true);
                } else {
                    startVoiceRecording();
                }
            });
        }

        if (voiceCancelBtn) {
            voiceCancelBtn.addEventListener('click', function(e) {
                e.preventDefault();
                stopVoiceRecording(false);
            });
        }

        if (voiceDoneBtn) {
            voiceDoneBtn.addEventListener('click', function(e) {
                e.preventDefault();
                stopVoiceRecording(true);
            });
        }

        // Form Submit
        form.addEventListener('submit', function(e) {
            e.preventDefault();
            const message = input.value.trim();
            if (!message) return;
            if (isRecording) {
                stopVoiceRecording(false);
            }
            submitChatMessage(message);
        });
    }

    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', initAiChatWidget);
    } else {
        initAiChatWidget();
    }
})();
</script>

