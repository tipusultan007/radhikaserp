<?php

namespace App\Http\Controllers;

use App\Models\AiChatMessage;
use App\Models\Setting;
use App\Services\GeminiService;
use Exception;
use Illuminate\Http\Request;

class AiChatController extends Controller
{
    protected GeminiService $gemini;

    public function __construct(GeminiService $gemini)
    {
        $this->gemini = $gemini;
    }

    /**
     * Check status of Gemini AI configuration.
     */
    public function status()
    {
        return response()->json([
            'configured' => $this->gemini->isConfigured(),
            'masked_key' => $this->gemini->getMaskedKey(),
            'model' => Setting::get('gemini_model', config('services.gemini.model', 'gemini-3.5-flash')),
        ]);
    }

    /**
     * Get persisted conversation messages for the logged-in user.
     */
    public function messages()
    {
        $userId = auth()->id();

        // Retrieve the most recent 50 messages in chronological order
        $messages = AiChatMessage::where('user_id', $userId)
            ->orderBy('id', 'desc')
            ->take(50)
            ->get()
            ->reverse()
            ->values();

        return response()->json([
            'success' => true,
            'messages' => $messages,
        ]);
    }

    /**
     * Send a message to the AI Assistant and execute any tools.
     */
    public function chat(Request $request)
    {
        $request->validate([
            'message' => 'required|string|max:2000',
        ]);

        if (!$this->gemini->isConfigured()) {
            return response()->json([
                'success' => false,
                'configured' => false,
                'message' => "Gemini API key is not configured. Please click the Settings/Key icon at the top of the chat to enter your free Google Gemini API key.",
            ], 400);
        }

        $userId = auth()->id();
        $userMessage = trim($request->input('message'));

        try {
            // Retrieve recent messages for this user to provide conversational memory
            $recentMessages = AiChatMessage::where('user_id', $userId)
                ->orderBy('id', 'desc')
                ->take(16)
                ->get()
                ->reverse();

            $history = [];
            foreach ($recentMessages as $msg) {
                if (empty($msg->message)) continue;
                $history[] = [
                    'role' => $msg->role === 'user' ? 'user' : 'model',
                    'parts' => [
                        ['text' => $msg->message]
                    ],
                ];
            }

            // Save user message to database
            AiChatMessage::create([
                'user_id' => $userId,
                'role' => 'user',
                'message' => $userMessage,
            ]);

            // Execute conversational turn with Gemini & any ERP tools
            $result = $this->gemini->chat($history, $userMessage);

            // Save AI reply and any executed actions to database
            AiChatMessage::create([
                'user_id' => $userId,
                'role' => 'assistant',
                'message' => $result['response'],
                'actions_taken' => !empty($result['actions_taken']) ? $result['actions_taken'] : null,
            ]);

            return response()->json([
                'success' => true,
                'response' => $result['response'],
                'actions_taken' => $result['actions_taken'],
            ]);
        } catch (Exception $e) {
            return response()->json([
                'success' => false,
                'message' => $e->getMessage(),
            ], 500);
        }
    }

    /**
     * Clear persisted conversation history for current logged-in user.
     */
    public function clearHistory()
    {
        $userId = auth()->id();
        AiChatMessage::where('user_id', $userId)->delete();

        // Also purge any legacy session key
        session()->forget('ai_copilot_history_' . ($userId ?? 'guest'));

        return response()->json([
            'success' => true,
            'message' => 'Chat history cleared.',
        ]);
    }

    /**
     * Save or update Gemini API key in settings.
     */
    public function saveApiKey(Request $request)
    {
        $request->validate([
            'api_key' => 'required|string|min:20|max:100',
        ]);

        try {
            $key = trim($request->input('api_key'));
            Setting::set('gemini_api_key', $key, 'string', 'ai', 'Google Gemini API Key for ERP AI Copilot');

            // Quick validation test with the new key
            $testService = new GeminiService();
            if (!$testService->isConfigured()) {
                throw new Exception("Key could not be activated.");
            }

            return response()->json([
                'success' => true,
                'message' => 'Gemini API key saved and activated successfully!',
                'masked_key' => $testService->getMaskedKey(),
            ]);
        } catch (Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Failed to save key: ' . $e->getMessage(),
            ], 500);
        }
    }
}
