<?php

namespace App\Http\Controllers;

use App\Models\Setting;
use Illuminate\Http\Request;

class SettingController extends Controller
{
    public function index()
    {
        $enableCreditLimit = Setting::isCreditLimitEnabled();
        $strictZero = Setting::isCreditLimitStrictZero();
        $geminiApiKey = Setting::get('gemini_api_key') ?: config('services.gemini.api_key');
        $geminiModel = Setting::get('gemini_model', config('services.gemini.model', 'gemini-3.5-flash'));

        return view('settings.index', compact('enableCreditLimit', 'strictZero', 'geminiApiKey', 'geminiModel'));
    }

    public function update(Request $request)
    {
        $enableCreditLimit = $request->boolean('enable_customer_credit_limit');
        $strictZero = $request->boolean('credit_limit_strict_zero');

        Setting::set(
            'enable_customer_credit_limit',
            $enableCreditLimit,
            'boolean',
            'sales',
            'Enforces credit limits for customers when creating sales or POS orders.'
        );

        Setting::set(
            'credit_limit_strict_zero',
            $strictZero,
            'boolean',
            'sales',
            'When enabled, customers with credit_limit = 0 cannot purchase on credit.'
        );

        if ($request->has('gemini_api_key')) {
            $geminiKey = trim($request->input('gemini_api_key', ''));
            Setting::set(
                'gemini_api_key',
                $geminiKey,
                'string',
                'ai',
                'Google Gemini API Key for ERP AI Copilot.'
            );
        }

        if ($request->filled('gemini_model')) {
            Setting::set(
                'gemini_model',
                $request->input('gemini_model'),
                'string',
                'ai',
                'Active Google Gemini model name.'
            );
        }

        return redirect()->route('settings.index')->with('success', 'System settings updated successfully.');
    }
}
