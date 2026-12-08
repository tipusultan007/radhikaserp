@extends('layouts.vertical', ['page_title' => 'System Settings', 'mode' => $mode ?? '', 'demo' => $demo ?? ''])

@section('content')
<div class="container-fluid">
    <div class="row">
        <div class="col-12">
            <div class="page-title-box justify-content-between d-flex align-items-md-center flex-md-row flex-column">
                <h4 class="page-title"><i class="ri-settings-4-line me-1"></i> System Settings</h4>
                <ol class="breadcrumb m-0">
                    <li class="breadcrumb-item"><a href="{{ route('home') }}">ERP</a></li>
                    <li class="breadcrumb-item active">Settings</li>
                </ol>
            </div>
        </div>
    </div>

    @if (session('success'))
        <div class="alert alert-success alert-dismissible fade show" role="alert">
            <i class="ri-check-line me-1"></i> {{ session('success') }}
            <button type="button" class="btn-close" data-bs-dismiss="alert" aria-label="Close"></button>
        </div>
    @endif

    @if (session('error'))
        <div class="alert alert-danger alert-dismissible fade show" role="alert">
            <i class="ri-error-warning-line me-1"></i> {{ session('error') }}
            <button type="button" class="btn-close" data-bs-dismiss="alert" aria-label="Close"></button>
        </div>
    @endif

    <div class="row">
        <div class="col-lg-8 col-xl-7">
            <form action="{{ route('settings.update') }}" method="POST">
                @csrf

                {{-- Card 1: Google Gemini AI Copilot Configuration --}}
                <div class="card shadow-sm border-0 mb-4">
                    <div class="card-header bg-light border-bottom d-flex align-items-center justify-content-between">
                        <h5 class="card-title mb-0 d-flex align-items-center">
                            <i class="ri-sparkling-fill text-primary me-2 fs-4"></i>
                            Google Gemini AI Copilot
                        </h5>
                        <span class="badge {{ !empty($geminiApiKey) ? 'bg-success-subtle text-success border border-success' : 'bg-warning-subtle text-warning border border-warning' }} px-2 py-1">
                            {{ !empty($geminiApiKey) ? 'ACTIVE & READY' : 'KEY REQUIRED' }}
                        </span>
                    </div>
                    <div class="card-body p-4">
                        <p class="text-muted font-13 mb-3">
                            Configure the Google Gemini API key used by the floating AI chatbot to automate sales creation, expense logging, stock queries, and customer due lookups.
                        </p>

                        <div class="mb-3">
                            <div class="d-flex justify-content-between align-items-center mb-1">
                                <label for="gemini_api_key" class="form-label fw-bold mb-0">Gemini API Key</label>
                                <a href="https://aistudio.google.com/app/apikey" target="_blank" class="fs-12 text-primary text-decoration-underline">
                                    <i class="ri-external-link-line me-1"></i>Get free API key from Google AI Studio
                                </a>
                            </div>
                            <div class="input-group">
                                <span class="input-group-text"><i class="ri-key-2-line"></i></span>
                                <input type="password" class="form-control" id="gemini_api_key" name="gemini_api_key" 
                                       value="{{ old('gemini_api_key', $geminiApiKey) }}" placeholder="Paste AIzaSy... API key here">
                                <button class="btn btn-outline-secondary" type="button" id="toggleKeyVisibility" title="Show / Hide Key">
                                    <i class="ri-eye-line" id="toggleKeyIcon"></i>
                                </button>
                                <button class="btn btn-outline-primary" type="button" id="testKeyBtn" title="Test Key Connection">
                                    <i class="ri-radar-line me-1"></i> Test
                                </button>
                            </div>
                            <small class="text-muted d-block mt-1">
                                <i class="ri-information-line me-1"></i> Free tier provides up to <strong>1,500 requests per day</strong> without requiring a credit card.
                            </small>
                            <div id="testKeyResult" class="mt-2 font-13" style="display: none;"></div>
                        </div>

                        <div class="mb-2">
                            <label for="gemini_model" class="form-label fw-bold">Gemini Model</label>
                            <select class="form-select" id="gemini_model" name="gemini_model">
                                <option value="gemini-3.5-flash" {{ ($geminiModel ?? 'gemini-3.5-flash') === 'gemini-3.5-flash' ? 'selected' : '' }}>
                                    gemini-3.5-flash (Recommended: Highest Free Quota & Speed)
                                </option>
                                <option value="gemini-3.5-flash-lite" {{ ($geminiModel ?? '') === 'gemini-3.5-flash-lite' ? 'selected' : '' }}>
                                    gemini-3.5-flash-lite (Ultra Fast & Lightweight)
                                </option>
                                <option value="gemini-flash-lite-latest" {{ ($geminiModel ?? '') === 'gemini-flash-lite-latest' ? 'selected' : '' }}>
                                    gemini-flash-lite-latest
                                </option>
                                <option value="gemini-2.5-flash" {{ ($geminiModel ?? '') === 'gemini-2.5-flash' ? 'selected' : '' }}>
                                    gemini-2.5-flash (20 requests/day limit on Free Tier)
                                </option>
                            </select>
                        </div>
                    </div>
                </div>

                {{-- Card 2: Customer Credit Limit Configuration --}}
                <div class="card shadow-sm border-0 mb-4">
                    <div class="card-header bg-light border-bottom">
                        <h5 class="card-title mb-0 d-flex align-items-center">
                            <i class="ri-shield-check-fill text-primary me-2 fs-4"></i>
                            Customer Credit Limit Configuration
                        </h5>
                    </div>
                    <div class="card-body p-4">
                        {{-- Setting 1: Enable Credit Limit --}}
                        <div class="p-3 rounded border mb-3 bg-light bg-opacity-50">
                            <div class="d-flex align-items-start justify-content-between">
                                <div class="me-3">
                                    <h6 class="fw-bold mb-1 fs-14">
                                        <i class="ri-toggle-line text-primary me-1"></i> Enable Customer Credit Limit Enforcement
                                    </h6>
                                    <p class="text-muted font-13 mb-0">
                                        When <strong>enabled</strong>, the system blocks sales and POS orders if the transaction causes a customer's total due to exceed their configured credit limit.
                                    </p>
                                    <p class="text-muted font-13 mb-0 mt-1">
                                        When <strong>disabled</strong>, all orders and sales proceed normally without any credit limit restrictions.
                                    </p>
                                </div>
                                <div class="form-check form-switch form-switch-lg mt-1">
                                    <input type="checkbox" class="form-check-input" id="enable_customer_credit_limit" 
                                           name="enable_customer_credit_limit" value="1" 
                                           {{ $enableCreditLimit ? 'checked' : '' }} style="cursor: pointer; transform: scale(1.3);">
                                </div>
                            </div>
                            <div class="mt-2 pt-2 border-top">
                                <span class="badge {{ $enableCreditLimit ? 'bg-soft-success text-success border border-success' : 'bg-soft-secondary text-secondary' }} px-2 py-1 font-12">
                                    Current Status: <strong>{{ $enableCreditLimit ? 'ACTIVE & ENFORCED' : 'DISABLED (NO LIMIT RESTRICTIONS)' }}</strong>
                                </span>
                            </div>
                        </div>

                        {{-- Setting 2: Strict Zero Mode --}}
                        <div class="p-3 rounded border mb-4 bg-light bg-opacity-50">
                            <div class="d-flex align-items-start justify-content-between">
                                <div class="me-3">
                                    <h6 class="fw-bold mb-1 fs-14">
                                        <i class="ri-prohibited-line text-warning me-1"></i> Strict Zero Limit Mode (No Credit for 0 Limit)
                                    </h6>
                                    <p class="text-muted font-13 mb-0">
                                        If <strong>checked</strong>, any customer with a credit limit of <code>৳ 0.00</code> will be strictly forbidden from purchasing on credit (must pay 100% upfront).
                                    </p>
                                    <p class="text-muted font-13 mb-0 mt-1">
                                        If <strong>unchecked (recommended)</strong>, customers with <code>৳ 0.00</code> credit limit have unconstrained credit until you explicitly set a specific limit (e.g. ৳ 50,000) on their profile.
                                    </p>
                                </div>
                                <div class="form-check form-switch form-switch-lg mt-1">
                                    <input type="checkbox" class="form-check-input" id="credit_limit_strict_zero" 
                                           name="credit_limit_strict_zero" value="1" 
                                           {{ $strictZero ? 'checked' : '' }} style="cursor: pointer; transform: scale(1.3);">
                                </div>
                            </div>
                        </div>

                        <div class="d-flex justify-content-end gap-2">
                            <a href="{{ route('customers.index') }}" class="btn btn-light"><i class="ri-arrow-left-line me-1"></i> Back to Customers</a>
                            <button type="submit" class="btn btn-primary px-4">
                                <i class="ri-save-3-line me-1"></i> Save Settings
                            </button>
                        </div>
                    </div>
                </div>
            </form>
        </div>

        <div class="col-lg-4 col-xl-5">
            {{-- Info Card 1: AI Copilot --}}
            <div class="card shadow-sm border-0 mb-4">
                <div class="card-header bg-light border-bottom">
                    <h5 class="card-title mb-0"><i class="ri-robot-2-line text-primary me-1"></i> About AI Copilot</h5>
                </div>
                <div class="card-body font-13 text-muted">
                    <p>The AI Copilot operates 24/7 as an ERP assistant directly within your dashboard:</p>
                    <ul class="ps-3 mb-0">
                        <li class="mb-2"><strong>Permanent Storage:</strong> The API key saved here is stored in the database and applied automatically to the chatbot for all staff sessions.</li>
                        <li class="mb-2"><strong>Zero Cost:</strong> Google AI Studio provides free access to Gemini Flash models with 1,500 daily requests.</li>
                        <li class="mb-2"><strong>Shortcut:</strong> Press <kbd>Alt + A</kbd> from anywhere in the ERP to open the chat.</li>
                        <li><strong>Safe Operations:</strong> Validates stock, calculates discounts, and logs double-entry accounting journals automatically.</li>
                    </ul>
                </div>
            </div>

            {{-- Info Card 2: Credit Limits --}}
            <div class="card shadow-sm border-0">
                <div class="card-header bg-light border-bottom">
                    <h5 class="card-title mb-0"><i class="ri-information-line text-info me-1"></i> How Credit Limits Work</h5>
                </div>
                <div class="card-body font-13 text-muted">
                    <ul class="ps-3 mb-0">
                        <li class="mb-2">
                            <strong>Setting Limits:</strong> Go to <a href="{{ route('customers.index') }}">Customers</a> &rarr; Edit a customer &rarr; set <strong>Credit Limit (in TK)</strong>.
                        </li>
                        <li class="mb-2">
                            <strong>Formula:</strong> <code>Projected Due = Current Due + Sale Due Amount</code>. If <code>Projected Due &gt; Credit Limit</code>, the sale is blocked with an informative message.
                        </li>
                        <li class="mb-2">
                            <strong>Wallet Payments:</strong> If a customer pays using their advance wallet, only the unpaid due portion is counted against their credit limit.
                        </li>
                        <li>
                            <strong>Switch Anytime:</strong> You can turn this enforcement on or off at any moment without affecting existing records.
                        </li>
                    </ul>
                </div>
            </div>
        </div>
    </div>
</div>
@endsection

@section('script')
<script>
document.addEventListener('DOMContentLoaded', function() {
    const keyInput = document.getElementById('gemini_api_key');
    const toggleBtn = document.getElementById('toggleKeyVisibility');
    const toggleIcon = document.getElementById('toggleKeyIcon');
    const testBtn = document.getElementById('testKeyBtn');
    const testResult = document.getElementById('testKeyResult');

    if (toggleBtn && keyInput) {
        toggleBtn.addEventListener('click', function() {
            if (keyInput.type === 'password') {
                keyInput.type = 'text';
                toggleIcon.className = 'ri-eye-off-line';
            } else {
                keyInput.type = 'password';
                toggleIcon.className = 'ri-eye-line';
            }
        });
    }

    if (testBtn && keyInput) {
        testBtn.addEventListener('click', function() {
            const key = keyInput.value.trim();
            if (!key) {
                testResult.style.display = 'block';
                testResult.innerHTML = '<span class="text-danger"><i class="ri-close-circle-line me-1"></i> Please paste an API key first.</span>';
                return;
            }

            testBtn.disabled = true;
            testBtn.innerHTML = '<span class="spinner-border spinner-border-sm me-1"></span> Testing...';
            testResult.style.display = 'none';

            fetch('{{ route("ai.key") }}', {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'X-CSRF-TOKEN': '{{ csrf_token() }}',
                    'Accept': 'application/json'
                },
                body: JSON.stringify({ api_key: key })
            })
            .then(res => res.json())
            .then(data => {
                testBtn.disabled = false;
                testBtn.innerHTML = '<i class="ri-radar-line me-1"></i> Test';
                testResult.style.display = 'block';

                if (data.success) {
                    testResult.innerHTML = '<span class="text-success fw-bold"><i class="ri-checkbox-circle-fill me-1"></i> Key is valid and active! Gemini AI is ready to use.</span>';
                } else {
                    testResult.innerHTML = '<span class="text-danger"><i class="ri-error-warning-fill me-1"></i> ' + (data.message || 'Key validation failed') + '</span>';
                }
            })
            .catch(err => {
                testBtn.disabled = false;
                testBtn.innerHTML = '<i class="ri-radar-line me-1"></i> Test';
                testResult.style.display = 'block';
                testResult.innerHTML = '<span class="text-danger"><i class="ri-error-warning-fill me-1"></i> Network error: ' + err.message + '</span>';
            });
        });
    }
});
</script>
@endsection
