<?php

namespace App\Services;

use App\Models\BalanceTransfer;
use App\Models\Batch;
use App\Models\ChartOfAccount;
use App\Models\Customer;
use App\Models\Expense;
use App\Models\ExpenseCategory;
use App\Models\Journal;
use App\Models\JournalEntry;
use App\Models\Product;
use App\Models\ProductVariant;
use App\Models\Purchase;
use App\Models\PurchaseItem;
use App\Models\SalaryPayment;
use App\Models\Sale;
use App\Models\SaleItem;
use App\Models\SalePayment;
use App\Models\Setting;
use App\Models\StockAdjustment;
use App\Models\StockTransfer;
use App\Models\StockTransferItem;
use App\Models\Supplier;
use App\Models\User;
use App\Models\Warehouse;
use App\Models\WarehouseStock;
use App\Services\DatabaseBackupService;
use Carbon\Carbon;
use Exception;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;

class GeminiService
{
    protected ?string $apiKey;
    protected string $model;
    protected string $baseUrl = 'https://generativelanguage.googleapis.com/v1beta/models';

    /**
     * Permissions a user must hold (all of them) to run each AI tool.
     * Mirrors the permission middleware on the equivalent web routes.
     * A tool missing from this map is never allowed.
     */
    public const TOOL_PERMISSIONS = [
        'create_sale' => ['create sales'],
        'create_expense' => ['create expenses'],
        'record_customer_payment' => ['settle customer dues'],
        'get_customer_info' => ['view customers'],
        'get_stock_info' => ['view products'],
        'get_daily_sales_summary' => ['view sales'],
        'get_financial_balances' => ['view financial reports'],
        'search_products' => ['view products'],
        'search_sales' => ['view sales'],
        'create_customer' => ['create customers'],
        'create_supplier' => ['create suppliers'],
        'get_supplier_info' => ['view suppliers'],
        'create_purchase' => ['create purchases'],
        'record_supplier_payment' => ['settle supplier payables'],
        'create_balance_transfer' => ['create journals'],
        'create_stock_transfer' => ['create stock transfers'],
        // The AI tool creates adjustments already approved.
        'create_stock_adjustment' => ['create stock adjustments', 'approve stock adjustments'],
        'pay_employee_salary' => ['manage salaries'],
        'get_employee_info' => ['view salaries'],
        'create_database_backup' => ['manage backups'],
        'get_executive_dashboard_summary' => ['view dashboard', 'view financial reports'],
    ];

    public function __construct()
    {
        $this->apiKey = Setting::get('gemini_api_key')
            ?: config('services.gemini.api_key') 
            ?: env('GEMINI_API_KEY');
        $this->model = Setting::get('gemini_model', config('services.gemini.model', 'gemini-3.5-flash'));
    }

    /**
     * Check if Gemini API key is configured.
     */
    public function isConfigured(): bool
    {
        return !empty($this->apiKey);
    }

    /**
     * Get the active API key (masked for safety).
     */
    public function getMaskedKey(): ?string
    {
        if (!$this->apiKey) return null;
        $len = strlen($this->apiKey);
        if ($len <= 8) return '****';
        return substr($this->apiKey, 0, 4) . '...' . substr($this->apiKey, -4);
    }

    /**
     * Execute a conversational turn with Gemini including tool calling.
     *
     * @param array $history Previous conversation contents formatted for Gemini
     * @param string $userMessage The new message from the user
     * @return array [ 'response' => string, 'history' => array, 'actions_taken' => array ]
     */
    public function chat(array $history, string $userMessage): array
    {
        if (!$this->isConfigured()) {
            throw new Exception("Gemini API key is not configured. Please configure your free Gemini API key to start chatting.");
        }

        // Clean incoming history to only retain human dialogue text turns
        $cleanHistory = [];
        foreach ($history as $turn) {
            if (!isset($turn['role'], $turn['parts']) || !is_array($turn['parts'])) continue;
            $textParts = [];
            foreach ($turn['parts'] as $p) {
                if (!empty($p['text']) && is_string($p['text'])) {
                    $textParts[] = ['text' => $p['text']];
                }
            }
            if (!empty($textParts)) {
                $cleanHistory[] = [
                    'role' => $turn['role'] === 'user' ? 'user' : 'model',
                    'parts' => $textParts,
                ];
            }
        }

        // Working contents for this multi-turn tool calling cycle
        $workingContents = $cleanHistory;
        $workingContents[] = [
            'role' => 'user',
            'parts' => [
                ['text' => $userMessage]
            ]
        ];

        $actionsTaken = [];
        $maxTurns = 5;
        $currentTurn = 0;
        $finalResponseText = '';

        while ($currentTurn < $maxTurns) {
            $currentTurn++;

            $payload = [
                'contents' => $workingContents,
                'systemInstruction' => [
                    'parts' => [
                        ['text' => $this->getSystemPrompt()]
                    ]
                ],
                'generationConfig' => [
                    'temperature' => 0.2,
                    'topP' => 0.95,
                    'maxOutputTokens' => 2048,
                ]
            ];

            // Only offer the tools this user is permitted to run.
            $allowedTools = $this->getAllowedToolDeclarations();
            if (!empty($allowedTools)) {
                $payload['tools'] = [
                    ['functionDeclarations' => $allowedTools]
                ];
            }

            // Candidate models with quota fallback
            $candidateModels = array_unique([
                $this->model,
                'gemini-3.5-flash',
                'gemini-3.5-flash-lite',
                'gemini-flash-lite-latest',
            ]);

            $response = null;
            $lastError = '';
            foreach ($candidateModels as $candidateModel) {
                $response = $this->callGeminiApi($candidateModel, $payload);
                if ($response->successful()) {
                    $this->model = $candidateModel; // remember working model
                    break;
                }

                $status = $response->status();
                $lastError = $response->json('error.message') ?? $response->body();
                // If 429 (quota exhausted), 404 (unavailable), or 503 (high demand), fall back to next model
                if ($status === 429 || $status === 404 || $status === 503) {
                    continue;
                }
                break;
            }

            if (!$response || !$response->successful()) {
                throw new Exception("Gemini API error ({$response?->status()}): {$lastError}");
            }

            $candidate = $response->json('candidates.0');
            if (!$candidate) {
                throw new Exception("No response received from Gemini.");
            }

            $modelParts = $candidate['content']['parts'] ?? [];

            // Sanitize parts for protobuf JSON serialization (empty args must be object, not list)
            // Preserve thoughtSignature and functionCall id for Gemini 3.5 reasoning compatibility
            $sanitizedModelParts = [];
            $functionCalls = [];
            foreach ($modelParts as $part) {
                if (isset($part['functionCall'])) {
                    $call = $part['functionCall'];
                    $functionCalls[] = $call;
                    if (empty($part['functionCall']['args'])) {
                        $part['functionCall']['args'] = (object)[];
                    }
                }
                $sanitizedModelParts[] = $part;
            }

            $workingContents[] = [
                'role' => 'model',
                'parts' => $sanitizedModelParts
            ];

            // If no function call, Gemini gave its final textual answer
            if (empty($functionCalls)) {
                $responseText = '';
                foreach ($modelParts as $part) {
                    if (isset($part['text'])) {
                        $responseText .= $part['text'];
                    }
                }
                $finalResponseText = $responseText;
                break;
            }

            // Execute each function call and prepare functionResponse parts
            $functionResponseParts = [];
            foreach ($functionCalls as $call) {
                $funcName = $call['name'];
                $args = $call['args'] ?? [];

                try {
                    $result = $this->executeTool($funcName, $args);
                    $actionsTaken[] = [
                        'tool' => $funcName,
                        'args' => $args,
                        'result' => $result
                    ];
                } catch (Exception $e) {
                    $result = [
                        'success' => false,
                        'error' => $e->getMessage()
                    ];
                    $actionsTaken[] = [
                        'tool' => $funcName,
                        'args' => $args,
                        'error' => $e->getMessage()
                    ];
                }

                $respItem = [
                    'name' => $funcName,
                    'response' => [
                        'result' => empty($result) ? (object)[] : $result
                    ]
                ];
                if (!empty($call['id'])) {
                    $respItem['id'] = $call['id'];
                }

                $functionResponseParts[] = [
                    'functionResponse' => $respItem
                ];
            }

            // Append function responses back into working contents
            $workingContents[] = [
                'role' => 'user',
                'parts' => $functionResponseParts
            ];
        }

        if (empty($finalResponseText)) {
            $finalResponseText = "Task completed successfully. Please check the action summary above.";
        }

        // Return clean textual history for long-term session storage
        $cleanHistory[] = [
            'role' => 'user',
            'parts' => [['text' => $userMessage]]
        ];
        $cleanHistory[] = [
            'role' => 'model',
            'parts' => [['text' => $finalResponseText]]
        ];

        return [
            'response' => $finalResponseText,
            'history' => $cleanHistory,
            'actions_taken' => $actionsTaken,
        ];
    }

    /**
     * Send HTTP request to Gemini with SSL certificate configuration.
     */
    protected function callGeminiApi(string $model, array $payload)
    {
        $url = "{$this->baseUrl}/{$model}:generateContent?key={$this->apiKey}";
        
        $request = Http::timeout(45)
            ->withHeaders(['Content-Type' => 'application/json']);

        $caPath = storage_path('certs/cacert.pem');
        if (file_exists($caPath)) {
            $request = $request->withOptions(['verify' => $caPath]);
        } elseif (app()->isLocal()) {
            $request = $request->withoutVerifying();
        }

        try {
            return $request->post($url, $payload);
        } catch (\Illuminate\Http\Client\ConnectionException $e) {
            // Automatic fallback if local Windows WAMP SSL verification issues occur
            if (str_contains($e->getMessage(), 'cURL error 60') || str_contains($e->getMessage(), 'SSL certificate')) {
                return Http::timeout(45)
                    ->withoutVerifying()
                    ->withHeaders(['Content-Type' => 'application/json'])
                    ->post($url, $payload);
            }
            throw $e;
        }
    }

    /**
     * System instruction giving domain awareness to Gemini.
     */
    protected function getSystemPrompt(): string
    {
        $today = Carbon::today()->format('Y-m-d (l)');
        $userName = auth()->user()?->name ?? 'Admin';
        
        return <<<PROMPT
You are Radhikas ERP AI Assistant — an intelligent, highly capable enterprise copilot integrated directly into the Radhikas Trade International ERP system.
Current Date: {$today}.
User: {$userName}.
Currency: ৳ (BDT - Bangladeshi Taka).

Business Domain:
- Radhikas Trade International is a dairy, ghee, butter, and food manufacturing & distribution enterprise.
- Key products include Ponir (Paneer, loose/bulk weighed in KG), Ghee, Butter, Sweets, and other consumer dairy items.
- Customers include retail shops, corporate clients, dealers, temples, and institutes across Bangladesh.

Your Capabilities (via Function Calling Tools):
1. Create Orders/Sales: Place new sales with customers, items, decimal quantities, delivery methods (bus, train, courier), and payment status.
2. Record Expenses: Log expense vouchers against categories with Cash or Bank payments.
3. Record Customer Payments: Receive dues or advance payments from customers.
4. Lookup Customer Dues & Ledgers: Check balances, credit limits, phone, address, and recent sales.
5. Create New Customer: Register regular customers, dealers, or special dealers with credit limit and address.
6. Create New Supplier: Register vendors and dairy suppliers.
7. Lookup Supplier Payables: Check supplier info, contact, and outstanding payable debts.
8. Create Purchases: Record incoming purchases from suppliers into warehouse stock with batch tracking.
9. Pay Supplier Dues: Settle payables to suppliers from Cash or Bank accounts.
10. Check Stock & Pricing: Check warehouse inventory quantities, unit weights, retail price, and dealer price.
11. Stock Transfers: Move stock between warehouses (e.g. Main Warehouse to branch).
12. Stock Adjustments: Record damages, spoilage, or inventory audit adjustments.
13. Balance Transfers: Transfer funds between accounts (Cash ➔ Bank ➔ Bkash/Nagad).
14. Employee Payroll & Salaries: Lookup employee details and pay monthly basic salaries or advances.
15. Executive Dashboard Summary: Instant executive briefing on today/monthly revenue, expenses, net profit, cash/bank balances, receivables, payables, and low stock items.
16. Database Backup: Instantly create a full SQL database backup.
17. Search Products, Sales & Suppliers: Rapid search across catalog and records.

Guidelines & Presentation Style:
- When a user asks you to perform an action (create sale, customer, supplier, purchase, expense, payment, transfer, adjustment, salary, backup), call the appropriate tool immediately.
- If customer or product queries are fuzzy (e.g. "Ponir", "Jamuna"), the tool will find the best match automatically.
- Support both English and Bengali (or Banglish) input naturally.
- In your responses, format all currency values in ৳ (e.g. ৳1,480).
- Provide clickable markdown links where applicable (e.g., [View Invoice #INV-20261111001](/sales/3173) or [Customer Profile](/customers/129) or [View Purchase](/purchases/12)).
- Always maintain double-entry accounting integrity and verify the tool results before answering.

CRITICAL FORMATTING RULES FOR YOUR RESPONSES:
- NEVER write monolithic paragraphs, long essays, or dense blocks of plain text.
- ALWAYS structure your replies with clear visual hierarchy so the user can understand instantly at a glance:
  1. Top Highlight / Summary: Start with a crisp bold 1-line headline or key stats badge (e.g. **📊 Today's Sales Summary** or **✅ Order Placed Successfully**).
  2. Data Tables: Whenever reporting multiple items, stocks, financial account balances, orders, or price lists, ALWAYS present them in a Markdown Table:
     | Item / Account | Details / Qty | Amount (৳) | Status |
     | :--- | :--- | :--- | :--- |
  3. Bullet Points: Use concise bullet points (`•` or `-`) for breakdowns, details, prerequisites, and next steps.
  4. Visual Status Emojis: Use meaningful badges (`✅ Success`, `💰 Revenue`, `📦 Stock`, `⚠️ Alert`, `💳 Payment`, `🚚 Delivery`).
  5. Bold Key Elements: Always bold numbers, monetary figures, quantities, order numbers, and customer names (e.g. **৳45,200**, **#INV-3173**, **1.35 kg**, **Goala Milk**).
  6. Concise & Direct: Keep text short, crisp, professional, and directly actionable.
PROMPT;
    }

    /**
     * Declare tools with JSON Schema for Gemini function calling.
     */
    protected function getToolDeclarations(): array
    {
        return [
            [
                'name' => 'create_sale',
                'description' => 'Create a new sale/order in the ERP. Calculates subtotal, total weight, delivery charge, updates customer due, records payments, and creates double-entry accounting journals.',
                'parameters' => [
                    'type' => 'OBJECT',
                    'properties' => [
                        'customer_query' => [
                            'type' => 'STRING',
                            'description' => 'Customer name, phone number, or ID (e.g. "Goala Milk", "01813939539", or "129").'
                        ],
                        'items' => [
                            'type' => 'ARRAY',
                            'description' => 'List of items to sell.',
                            'items' => [
                                'type' => 'OBJECT',
                                'properties' => [
                                    'product_query' => [
                                        'type' => 'STRING',
                                        'description' => 'Product or variant name, SKU, or ID (e.g. "Ponir 1kg", "Ghee 500g").'
                                    ],
                                    'qty' => [
                                        'type' => 'NUMBER',
                                        'description' => 'Quantity to sell (supports decimals like 1.25 for loose items like Ponir).'
                                    ],
                                    'unit_price' => [
                                        'type' => 'NUMBER',
                                        'description' => 'Optional custom unit price. If omitted, the variant default or dealer price will be used.'
                                    ]
                                ],
                                'required' => ['product_query', 'qty']
                            ]
                        ],
                        'paid_amount' => [
                            'type' => 'NUMBER',
                            'description' => 'Amount paid upfront by customer (defaults to 0 for full due).'
                        ],
                        'payment_method' => [
                            'type' => 'STRING',
                            'description' => 'Payment method: "cash", "bank", or a Chart of Account name/ID. Defaults to "cash" if paid_amount > 0.'
                        ],
                        'delivery_method' => [
                            'type' => 'STRING',
                            'description' => 'Delivery method: "pickup", "own_delivery", "by_bus", "by_train", "steadfast", or empty for none.'
                        ],
                        'discount' => [
                            'type' => 'NUMBER',
                            'description' => 'Discount amount in BDT (defaults to 0).'
                        ],
                        'delivery_charge' => [
                            'type' => 'NUMBER',
                            'description' => 'Delivery charge in BDT (defaults to 0).'
                        ],
                        'notes' => [
                            'type' => 'STRING',
                            'description' => 'Optional notes or shipping instructions.'
                        ]
                    ],
                    'required' => ['customer_query', 'items']
                ]
            ],
            [
                'name' => 'create_expense',
                'description' => 'Record an expense voucher in the ERP. Creates the expense record and double-entry accounting journal (debits expense account, credits cash/bank).',
                'parameters' => [
                    'type' => 'OBJECT',
                    'properties' => [
                        'category_query' => [
                            'type' => 'STRING',
                            'description' => 'Expense category name (e.g. "Office Snacks", "Transportation", "Utilities", "Salary", "Fuel").'
                        ],
                        'amount' => [
                            'type' => 'NUMBER',
                            'description' => 'Expense amount in BDT.'
                        ],
                        'payment_method' => [
                            'type' => 'STRING',
                            'description' => 'Payment account: "cash" or bank account name. Defaults to "cash".'
                        ],
                        'notes' => [
                            'type' => 'STRING',
                            'description' => 'Description or purpose of the expense.'
                        ],
                        'date' => [
                            'type' => 'STRING',
                            'description' => 'Date of expense in YYYY-MM-DD. Defaults to today.'
                        ]
                    ],
                    'required' => ['category_query', 'amount']
                ]
            ],
            [
                'name' => 'record_customer_payment',
                'description' => 'Record a payment received from a customer towards their due balance or as advance.',
                'parameters' => [
                    'type' => 'OBJECT',
                    'properties' => [
                        'customer_query' => [
                            'type' => 'STRING',
                            'description' => 'Customer name, phone, or ID.'
                        ],
                        'amount' => [
                            'type' => 'NUMBER',
                            'description' => 'Amount received in BDT.'
                        ],
                        'payment_method' => [
                            'type' => 'STRING',
                            'description' => 'Account received into ("cash", "bank"). Defaults to "cash".'
                        ],
                        'notes' => [
                            'type' => 'STRING',
                            'description' => 'Reference or receipt note.'
                        ]
                    ],
                    'required' => ['customer_query', 'amount']
                ]
            ],
            [
                'name' => 'get_customer_info',
                'description' => 'Retrieve customer profile details, current total due balance, wallet/advance balance, credit limit, and recent sales.',
                'parameters' => [
                    'type' => 'OBJECT',
                    'properties' => [
                        'query' => [
                            'type' => 'STRING',
                            'description' => 'Customer name, phone number, or ID.'
                        ]
                    ],
                    'required' => ['query']
                ]
            ],
            [
                'name' => 'get_stock_info',
                'description' => 'Check current inventory stock levels, unit weights, and pricing for products or variants across warehouses.',
                'parameters' => [
                    'type' => 'OBJECT',
                    'properties' => [
                        'query' => [
                            'type' => 'STRING',
                            'description' => 'Product or variant name, category, or SKU (e.g. "Ponir", "Ghee"). Leave empty to get low stock items.'
                        ]
                    ]
                ]
            ],
            [
                'name' => 'get_daily_sales_summary',
                'description' => 'Get a summary of sales, total revenue, collected payments, and new dues for today or a specific date.',
                'parameters' => [
                    'type' => 'OBJECT',
                    'properties' => [
                        'date' => [
                            'type' => 'STRING',
                            'description' => 'Date in YYYY-MM-DD format. Defaults to today.'
                        ]
                    ]
                ]
            ],
            [
                'name' => 'get_financial_balances',
                'description' => 'Get current financial balances for Cash, Bank accounts, Accounts Receivable (Total Customer Dues), and Advances.',
                'parameters' => [
                    'type' => 'OBJECT',
                    'properties' => new \stdClass()
                ]
            ],
            [
                'name' => 'search_products',
                'description' => 'Search products and variants in catalog with pricing and SKU.',
                'parameters' => [
                    'type' => 'OBJECT',
                    'properties' => [
                        'query' => [
                            'type' => 'STRING',
                            'description' => 'Search keywords.'
                        ]
                    ],
                    'required' => ['query']
                ]
            ],
            [
                'name' => 'search_sales',
                'description' => 'Search sales and orders by invoice number, customer name, or date range.',
                'parameters' => [
                    'type' => 'OBJECT',
                    'properties' => [
                        'query' => [
                            'type' => 'STRING',
                            'description' => 'Invoice number (e.g. INV-20261111001) or customer name.'
                        ],
                        'limit' => [
                            'type' => 'INTEGER',
                            'description' => 'Max records to return (defaults to 5).'
                        ]
                    ]
                ]
            ],
            [
                'name' => 'create_customer',
                'description' => 'Register a new customer or dealer in the ERP.',
                'parameters' => [
                    'type' => 'OBJECT',
                    'properties' => [
                        'name' => ['type' => 'STRING', 'description' => 'Full name or company name of the customer.'],
                        'phone' => ['type' => 'STRING', 'description' => 'Customer phone number (required & unique).'],
                        'customer_type' => ['type' => 'STRING', 'description' => '"customer", "dealer", or "special_dealer". Defaults to "customer".'],
                        'credit_limit' => ['type' => 'NUMBER', 'description' => 'Credit limit in BDT. Defaults to 0.'],
                        'address' => ['type' => 'STRING', 'description' => 'Address / city.'],
                        'opening_balance' => ['type' => 'NUMBER', 'description' => 'Initial opening balance in BDT (defaults to 0).']
                    ],
                    'required' => ['name', 'phone']
                ]
            ],
            [
                'name' => 'create_supplier',
                'description' => 'Register a new supplier or vendor in the ERP.',
                'parameters' => [
                    'type' => 'OBJECT',
                    'properties' => [
                        'name' => ['type' => 'STRING', 'description' => 'Supplier company or individual name.'],
                        'phone' => ['type' => 'STRING', 'description' => 'Phone number.'],
                        'address' => ['type' => 'STRING', 'description' => 'Address / city.'],
                        'country' => ['type' => 'STRING', 'description' => 'Country (defaults to Bangladesh).'],
                        'total_payable' => ['type' => 'NUMBER', 'description' => 'Initial opening payable in BDT.']
                    ],
                    'required' => ['name', 'phone']
                ]
            ],
            [
                'name' => 'get_supplier_info',
                'description' => 'Retrieve supplier profile, contact details, outstanding payables, and recent purchase history.',
                'parameters' => [
                    'type' => 'OBJECT',
                    'properties' => [
                        'query' => ['type' => 'STRING', 'description' => 'Supplier name, phone, or ID.']
                    ],
                    'required' => ['query']
                ]
            ],
            [
                'name' => 'create_purchase',
                'description' => 'Record an incoming purchase from a supplier into warehouse stock with batch tracking and accounting entries.',
                'parameters' => [
                    'type' => 'OBJECT',
                    'properties' => [
                        'supplier_query' => ['type' => 'STRING', 'description' => 'Supplier name, phone, or ID.'],
                        'warehouse_query' => ['type' => 'STRING', 'description' => 'Warehouse name or ID (defaults to primary warehouse).'],
                        'items' => [
                            'type' => 'ARRAY',
                            'description' => 'List of items purchased.',
                            'items' => [
                                'type' => 'OBJECT',
                                'properties' => [
                                    'product_query' => ['type' => 'STRING', 'description' => 'Product variant name or SKU.'],
                                    'qty' => ['type' => 'NUMBER', 'description' => 'Quantity purchased.'],
                                    'unit_cost' => ['type' => 'NUMBER', 'description' => 'Unit cost in BDT.']
                                ],
                                'required' => ['product_query', 'qty', 'unit_cost']
                            ]
                        ],
                        'payment_method' => ['type' => 'STRING', 'description' => '"cash", "bank", or leave empty if unpaid/due.'],
                        'paid_amount' => ['type' => 'NUMBER', 'description' => 'Upfront amount paid in BDT.'],
                        'purchase_type' => ['type' => 'STRING', 'description' => '"local" or "imported". Defaults to "local".']
                    ],
                    'required' => ['supplier_query', 'items']
                ]
            ],
            [
                'name' => 'record_supplier_payment',
                'description' => 'Pay a supplier to settle accounts payable debt with double-entry journal vouchers.',
                'parameters' => [
                    'type' => 'OBJECT',
                    'properties' => [
                        'supplier_query' => ['type' => 'STRING', 'description' => 'Supplier name, phone, or ID.'],
                        'amount' => ['type' => 'NUMBER', 'description' => 'Payment amount in BDT.'],
                        'payment_method' => ['type' => 'STRING', 'description' => '"cash", "bank", or specific account name. Defaults to "cash".'],
                        'notes' => ['type' => 'STRING', 'description' => 'Payment reference or notes.']
                    ],
                    'required' => ['supplier_query', 'amount']
                ]
            ],
            [
                'name' => 'create_balance_transfer',
                'description' => 'Transfer money between financial accounts (e.g. Cash to Bank, Bank to Bkash, Cash to Nagad).',
                'parameters' => [
                    'type' => 'OBJECT',
                    'properties' => [
                        'from_account' => ['type' => 'STRING', 'description' => 'Source account name (e.g. "Cash", "DBBL", "SEBL").'],
                        'to_account' => ['type' => 'STRING', 'description' => 'Destination account name (e.g. "DBBL", "Cash", "Bkash").'],
                        'amount' => ['type' => 'NUMBER', 'description' => 'Amount to transfer in BDT.'],
                        'notes' => ['type' => 'STRING', 'description' => 'Transfer remarks or reference.']
                    ],
                    'required' => ['from_account', 'to_account', 'amount']
                ]
            ],
            [
                'name' => 'create_stock_transfer',
                'description' => 'Transfer inventory stock between two warehouses.',
                'parameters' => [
                    'type' => 'OBJECT',
                    'properties' => [
                        'from_warehouse' => ['type' => 'STRING', 'description' => 'Source warehouse name or ID.'],
                        'to_warehouse' => ['type' => 'STRING', 'description' => 'Destination warehouse name or ID.'],
                        'items' => [
                            'type' => 'ARRAY',
                            'description' => 'List of items to transfer.',
                            'items' => [
                                'type' => 'OBJECT',
                                'properties' => [
                                    'product_query' => ['type' => 'STRING', 'description' => 'Product variant name or SKU.'],
                                    'qty' => ['type' => 'NUMBER', 'description' => 'Quantity to transfer.']
                                ],
                                'required' => ['product_query', 'qty']
                            ]
                        ],
                        'notes' => ['type' => 'STRING', 'description' => 'Transfer remarks.']
                    ],
                    'required' => ['from_warehouse', 'to_warehouse', 'items']
                ]
            ],
            [
                'name' => 'create_stock_adjustment',
                'description' => 'Adjust inventory stock for damage, spoilage, wastage, or audit discrepancies.',
                'parameters' => [
                    'type' => 'OBJECT',
                    'properties' => [
                        'warehouse_query' => ['type' => 'STRING', 'description' => 'Warehouse name or ID.'],
                        'type' => ['type' => 'STRING', 'description' => '"decrease" (for damage/loss) or "increase" (for surplus).'],
                        'product_query' => ['type' => 'STRING', 'description' => 'Product variant or item name.'],
                        'qty' => ['type' => 'NUMBER', 'description' => 'Quantity to adjust.'],
                        'reason' => ['type' => 'STRING', 'description' => 'Reason (e.g. "Damage", "Spoilage", "Wastage", "Audit count").']
                    ],
                    'required' => ['warehouse_query', 'type', 'product_query', 'qty', 'reason']
                ]
            ],
            [
                'name' => 'pay_employee_salary',
                'description' => 'Record an employee salary payment or advance with accounting entries.',
                'parameters' => [
                    'type' => 'OBJECT',
                    'properties' => [
                        'employee_query' => ['type' => 'STRING', 'description' => 'Employee name, email, or user ID.'],
                        'amount' => ['type' => 'NUMBER', 'description' => 'Payment amount in BDT.'],
                        'payment_month' => ['type' => 'STRING', 'description' => 'Month in YYYY-MM (defaults to current month).'],
                        'payment_type' => ['type' => 'STRING', 'description' => '"full", "partial", or "advance". Defaults to "full".'],
                        'payment_method' => ['type' => 'STRING', 'description' => '"cash" or bank account name. Defaults to "cash".'],
                        'notes' => ['type' => 'STRING', 'description' => 'Remarks.']
                    ],
                    'required' => ['employee_query', 'amount']
                ]
            ],
            [
                'name' => 'get_employee_info',
                'description' => 'Lookup employee profile, designation, basic salary, join date, and recent salary history.',
                'parameters' => [
                    'type' => 'OBJECT',
                    'properties' => [
                        'query' => ['type' => 'STRING', 'description' => 'Employee name, email, or user ID.']
                    ],
                    'required' => ['query']
                ]
            ],
            [
                'name' => 'create_database_backup',
                'description' => 'Trigger a full SQL database backup of the Radhikas ERP database.',
                'parameters' => [
                    'type' => 'OBJECT',
                    'properties' => [
                        'custom_name' => ['type' => 'STRING', 'description' => 'Optional label or prefix for the backup.']
                    ]
                ]
            ],
            [
                'name' => 'get_executive_dashboard_summary',
                'description' => 'Get an executive ERP briefing on sales revenue, expenses, net profit, cash/bank balances, receivables, payables, and low stock items.',
                'parameters' => [
                    'type' => 'OBJECT',
                    'properties' => [
                        'period' => ['type' => 'STRING', 'description' => '"today", "this_month", or "all_time". Defaults to "today".']
                    ]
                ]
            ]
        ];
    }

    /**
     * Dispatch and execute a tool function.
     */
    /**
     * Whether the current user may run the given tool.
     */
    public function userCanUseTool(string $name, $user = null): bool
    {
        $user = $user ?? auth()->user();
        $required = self::TOOL_PERMISSIONS[$name] ?? null;

        if (!$user || $required === null) {
            return false;
        }

        foreach ($required as $permission) {
            if (!$user->can($permission)) {
                return false;
            }
        }

        return true;
    }

    /**
     * Tool declarations filtered to what the current user is permitted to run.
     */
    protected function getAllowedToolDeclarations(): array
    {
        return array_values(array_filter(
            $this->getToolDeclarations(),
            fn ($tool) => $this->userCanUseTool($tool['name'])
        ));
    }

    protected function executeTool(string $name, array $args): array
    {
        // Enforce permissions at execution time too; never trust the model's tool choice.
        if (!$this->userCanUseTool($name)) {
            return [
                'success' => false,
                'error' => "Permission denied: you are not allowed to perform '{$name}'. Ask an administrator for access.",
            ];
        }

        return match ($name) {
            'create_sale' => $this->toolCreateSale($args),
            'create_expense' => $this->toolCreateExpense($args),
            'record_customer_payment' => $this->toolRecordCustomerPayment($args),
            'get_customer_info' => $this->toolGetCustomerInfo($args),
            'get_stock_info' => $this->toolGetStockInfo($args),
            'get_daily_sales_summary' => $this->toolGetDailySalesSummary($args),
            'get_financial_balances' => $this->toolGetFinancialBalances(),
            'search_products' => $this->toolSearchProducts($args),
            'search_sales' => $this->toolSearchSales($args),
            'create_customer' => $this->toolCreateCustomer($args),
            'create_supplier' => $this->toolCreateSupplier($args),
            'get_supplier_info' => $this->toolGetSupplierInfo($args),
            'create_purchase' => $this->toolCreatePurchase($args),
            'record_supplier_payment' => $this->toolRecordSupplierPayment($args),
            'create_balance_transfer' => $this->toolCreateBalanceTransfer($args),
            'create_stock_transfer' => $this->toolCreateStockTransfer($args),
            'create_stock_adjustment' => $this->toolCreateStockAdjustment($args),
            'pay_employee_salary' => $this->toolPayEmployeeSalary($args),
            'get_employee_info' => $this->toolGetEmployeeInfo($args),
            'create_database_backup' => $this->toolCreateDatabaseBackup($args),
            'get_executive_dashboard_summary' => $this->toolGetExecutiveDashboardSummary($args),
            default => throw new Exception("Unknown tool: {$name}"),
        };
    }

    // ==========================================
    // TOOL IMPLEMENTATIONS
    // ==========================================

    protected function toolCreateSale(array $args): array
    {
        $customer = $this->findCustomer($args['customer_query'] ?? '');
        if (!$customer) {
            return [
                'success' => false,
                'error' => "Customer '{$args['customer_query']}' not found in ERP. Please register them first or use exact name/phone."
            ];
        }

        $items = $args['items'] ?? [];
        if (empty($items)) {
            return [
                'success' => false,
                'error' => "At least one product item is required to create a sale."
            ];
        }

        DB::beginTransaction();
        try {
            $date = Carbon::today()->toDateString();
            $warehouse = Warehouse::first();
            $customerType = $customer->customer_type ?? 'customer';

            $totalSubtotal = 0;
            $grandTotalWeight = 0;
            $saleLines = [];

            foreach ($items as $item) {
                $variant = $this->findProductVariant($item['product_query'] ?? '');
                if (!$variant) {
                    throw new Exception("Product or variant '{$item['product_query']}' was not found in catalog.");
                }

                $qty = (float)($item['qty'] ?? 0);
                if ($qty <= 0) {
                    throw new Exception("Invalid quantity for product {$variant->name}. Must be > 0.");
                }

                // Determine unit price: custom or dealer or retail
                if (isset($item['unit_price']) && (float)$item['unit_price'] > 0) {
                    $unitPrice = (float)$item['unit_price'];
                } elseif ($customerType === 'dealer' && (float)$variant->dealer_price > 0) {
                    $unitPrice = (float)$variant->dealer_price;
                } elseif ($customerType === 'special_dealer' && (float)$variant->special_dealer_price > 0) {
                    $unitPrice = (float)$variant->special_dealer_price;
                } else {
                    $unitPrice = (float)$variant->price;
                }

                $lineTotal = $qty * $unitPrice;
                $unitQty = $variant->getBaseQuantity();
                $lineWeight = $qty * $unitQty;

                $totalSubtotal += $lineTotal;
                $grandTotalWeight += $lineWeight;

                $saleLines[] = [
                    'variant' => $variant,
                    'qty' => $qty,
                    'unit_price' => $unitPrice,
                    'total_price' => $lineTotal,
                    'total_weight' => $lineWeight,
                ];
            }

            $discount = max(0, (float)($args['discount'] ?? 0));
            $deliveryCharge = max(0, (float)($args['delivery_charge'] ?? 0));
            $grandTotal = max(0, $totalSubtotal + $deliveryCharge - $discount);

            $paidAmount = min($grandTotal, max(0, (float)($args['paid_amount'] ?? 0)));
            $dueAmount = max(0, $grandTotal - $paidAmount);

            $paymentStatus = 'unpaid';
            if ($paidAmount >= $grandTotal && $grandTotal > 0) {
                $paymentStatus = 'paid';
            } elseif ($paidAmount > 0) {
                $paymentStatus = 'partial';
            }

            // Create unique invoice number
            $invoiceNo = 'INV-' . date('Ymd') . '-' . strtoupper(Str::random(4));

            $deliveryMethod = $args['delivery_method'] ?? null;
            $deliveryStatus = ($deliveryMethod === 'steadfast') ? 'accepted' : 'pending';

            $sale = Sale::create([
                'invoice_no' => $invoiceNo,
                'customer_id' => $customer->id,
                'warehouse_id' => $warehouse?->id ?? 1,
                'date' => $date,
                'subtotal' => $totalSubtotal,
                'discount' => $discount,
                'delivery_charge' => $deliveryCharge,
                'total' => $grandTotal,
                'paid_amount' => $paidAmount,
                'due_amount' => $dueAmount,
                'payment_status' => $paymentStatus,
                'payment_method' => $paidAmount > 0 ? ($args['payment_method'] ?? 'cash') : null,
                'delivery_method' => $deliveryMethod,
                'delivery_type' => 0,
                'delivery_status' => $deliveryStatus,
                'shipping_address' => $args['notes'] ?? $customer->address,
                'total_weight' => $grandTotalWeight,
                'created_by' => auth()->id() ?? 1,
            ]);

            // Save Sale Items
            foreach ($saleLines as $line) {
                SaleItem::create([
                    'sale_id' => $sale->id,
                    'product_variant_id' => $line['variant']->id,
                    'batch_id' => null,
                    'qty' => $line['qty'],
                    'unit_price' => $line['unit_price'],
                    'total_price' => $line['total_price'],
                    'total_weight' => $line['total_weight'],
                ]);
            }

            // Update Customer Due
            if ($dueAmount > 0) {
                $customer->total_due += $dueAmount;
                $customer->save();
            }

            // Record Payment if paid amount > 0
            if ($paidAmount > 0) {
                SalePayment::create([
                    'sale_id' => $sale->id,
                    'amount' => $paidAmount,
                    'method' => $args['payment_method'] ?? 'cash',
                    'date' => $date,
                    'reference' => 'AI Copilot POS Payment',
                ]);
            }

            // Accounting Entries (Double Entry Journal)
            $salesRevAcc = ChartOfAccount::firstOrCreate(['name' => 'Sales Revenue', 'type' => 'income']);
            $arAcc = ChartOfAccount::firstOrCreate(['name' => 'Accounts Receivable', 'type' => 'asset']);
            $cashAcc = ChartOfAccount::where('name', 'like', '%' . ($args['payment_method'] ?? 'cash') . '%')->first()
                ?? ChartOfAccount::firstOrCreate(['name' => 'Cash', 'type' => 'asset']);

            $journal = Journal::create([
                'journal_no' => 'JNL-' . strtoupper(Str::random(6)),
                'date' => $date,
                'reference_type' => Sale::class,
                'reference_id' => $sale->id,
                'notes' => "Sale {$invoiceNo} to {$customer->name}",
                'created_by' => auth()->id() ?? 1,
            ]);

            // Credit Sales Revenue
            JournalEntry::create([
                'journal_id' => $journal->id,
                'account_id' => $salesRevAcc->id,
                'type' => 'credit',
                'amount' => $grandTotal,
            ]);

            // Debit Cash for paid portion
            if ($paidAmount > 0) {
                JournalEntry::create([
                    'journal_id' => $journal->id,
                    'account_id' => $cashAcc->id,
                    'type' => 'debit',
                    'amount' => $paidAmount,
                ]);
            }

            // Debit Accounts Receivable for due portion
            if ($dueAmount > 0) {
                JournalEntry::create([
                    'journal_id' => $journal->id,
                    'account_id' => $arAcc->id,
                    'type' => 'debit',
                    'amount' => $dueAmount,
                ]);
            }

            DB::commit();

            return [
                'success' => true,
                'sale_id' => $sale->id,
                'invoice_no' => $sale->invoice_no,
                'customer' => $customer->name,
                'total' => $grandTotal,
                'paid_amount' => $paidAmount,
                'due_amount' => $dueAmount,
                'total_weight_kg' => round($grandTotalWeight, 3),
                'items_count' => count($saleLines),
                'payment_status' => ucfirst($paymentStatus),
                'delivery_method' => $deliveryMethod ?: 'None / Handover',
                'view_url' => url('/sales/' . $sale->id),
            ];
        } catch (Exception $e) {
            DB::rollBack();
            Log::error("Gemini create_sale failed: " . $e->getMessage());
            return [
                'success' => false,
                'error' => $e->getMessage()
            ];
        }
    }

    protected function toolCreateExpense(array $args): array
    {
        $amount = (float)($args['amount'] ?? 0);
        if ($amount <= 0) {
            return ['success' => false, 'error' => 'Expense amount must be greater than zero.'];
        }

        $categoryName = trim($args['category_query'] ?? 'General Expense');
        $category = ExpenseCategory::where('name', 'like', "%{$categoryName}%")->first();
        if (!$category) {
            $category = ExpenseCategory::create(['name' => $categoryName]);
        }

        $date = !empty($args['date']) ? $args['date'] : Carbon::today()->toDateString();
        $voucherNo = 'EXP-' . date('Ymd') . '-' . strtoupper(Str::random(4));

        DB::beginTransaction();
        try {
            $expenseAcc = ChartOfAccount::firstOrCreate(
                ['name' => $category->name . ' Expense'],
                ['type' => 'expense']
            );

            $paymentMethodQuery = $args['payment_method'] ?? 'cash';
            $cashAcc = ChartOfAccount::where('name', 'like', "%{$paymentMethodQuery}%")->first()
                ?? ChartOfAccount::firstOrCreate(['name' => 'Cash', 'type' => 'asset']);

            $expense = Expense::create([
                'voucher_no' => $voucherNo,
                'expense_category_id' => $category->id,
                'account_id' => $cashAcc->id,
                'date' => $date,
                'amount' => $amount,
                'notes' => $args['notes'] ?? 'Logged via AI Copilot',
                'created_by' => auth()->id() ?? 1,
            ]);

            $journal = Journal::create([
                'journal_no' => 'JNL-' . strtoupper(Str::random(6)),
                'date' => $date,
                'reference_type' => Expense::class,
                'reference_id' => $expense->id,
                'notes' => "Expense: {$category->name} ({$voucherNo})",
                'created_by' => auth()->id() ?? 1,
            ]);

            // Debit Expense
            JournalEntry::create([
                'journal_id' => $journal->id,
                'account_id' => $expenseAcc->id,
                'type' => 'debit',
                'amount' => $amount,
            ]);

            // Credit Cash / Bank
            JournalEntry::create([
                'journal_id' => $journal->id,
                'account_id' => $cashAcc->id,
                'type' => 'credit',
                'amount' => $amount,
            ]);

            DB::commit();

            return [
                'success' => true,
                'voucher_no' => $voucherNo,
                'category' => $category->name,
                'amount' => $amount,
                'payment_method' => $cashAcc->name,
                'date' => $date,
                'view_url' => url('/expenses'),
            ];
        } catch (Exception $e) {
            DB::rollBack();
            return ['success' => false, 'error' => $e->getMessage()];
        }
    }

    protected function toolRecordCustomerPayment(array $args): array
    {
        $customer = $this->findCustomer($args['customer_query'] ?? '');
        if (!$customer) {
            return ['success' => false, 'error' => "Customer '{$args['customer_query']}' not found."];
        }

        $amount = (float)($args['amount'] ?? 0);
        if ($amount <= 0) {
            return ['success' => false, 'error' => 'Payment amount must be greater than zero.'];
        }

        DB::beginTransaction();
        try {
            $date = Carbon::today()->toDateString();
            $currentDue = (float)$customer->total_due;

            $dueSettled = min($currentDue, $amount);
            $newAdvance = max(0, $amount - $currentDue);

            $customer->total_due = max(0, $currentDue - $amount);
            if ($newAdvance > 0) {
                $customer->wallet_balance += $newAdvance;
            }
            $customer->save();

            $cashAcc = ChartOfAccount::where('name', 'like', '%' . ($args['payment_method'] ?? 'cash') . '%')->first()
                ?? ChartOfAccount::firstOrCreate(['name' => 'Cash', 'type' => 'asset']);
            $arAcc = ChartOfAccount::firstOrCreate(['name' => 'Accounts Receivable', 'type' => 'asset']);

            $voucherNo = 'CPV-' . date('Ymd') . '-' . strtoupper(Str::random(4));
            $journal = Journal::create([
                'journal_no' => 'JNL-' . strtoupper(Str::random(6)),
                'date' => $date,
                'reference_type' => Customer::class,
                'reference_id' => $customer->id,
                'notes' => "Customer payment {$voucherNo} from {$customer->name}",
                'created_by' => auth()->id() ?? 1,
            ]);

            // Debit Cash
            JournalEntry::create([
                'journal_id' => $journal->id,
                'account_id' => $cashAcc->id,
                'type' => 'debit',
                'amount' => $amount,
            ]);

            // Credit Accounts Receivable
            JournalEntry::create([
                'journal_id' => $journal->id,
                'account_id' => $arAcc->id,
                'type' => 'credit',
                'amount' => $amount,
            ]);

            DB::commit();

            return [
                'success' => true,
                'voucher_no' => $voucherNo,
                'customer' => $customer->name,
                'amount_paid' => $amount,
                'due_settled' => $dueSettled,
                'new_advance' => $newAdvance,
                'remaining_due' => (float)$customer->total_due,
                'wallet_balance' => (float)$customer->wallet_balance,
                'view_url' => url('/customers/' . $customer->id),
            ];
        } catch (Exception $e) {
            DB::rollBack();
            return ['success' => false, 'error' => $e->getMessage()];
        }
    }

    protected function toolGetCustomerInfo(array $args): array
    {
        $customer = $this->findCustomer($args['query'] ?? '');
        if (!$customer) {
            return ['success' => false, 'error' => "Customer not found matching '{$args['query']}'."];
        }

        $recentSales = Sale::where('customer_id', $customer->id)
            ->latest('date')
            ->take(5)
            ->get(['id', 'invoice_no', 'date', 'total', 'paid_amount', 'due_amount', 'payment_status']);

        return [
            'success' => true,
            'id' => $customer->id,
            'name' => $customer->name,
            'phone' => $customer->phone,
            'address' => $customer->address,
            'customer_type' => ucfirst($customer->customer_type ?? 'customer'),
            'total_due' => (float)$customer->total_due,
            'wallet_balance' => (float)$customer->wallet_balance,
            'credit_limit' => (float)$customer->credit_limit,
            'recent_sales' => $recentSales->map(fn($s) => [
                'id' => $s->id,
                'invoice_no' => $s->invoice_no,
                'date' => $s->date,
                'total' => (float)$s->total,
                'due' => (float)$s->due_amount,
                'status' => ucfirst($s->payment_status),
                'view_url' => url('/sales/' . $s->id),
            ])->toArray(),
            'profile_url' => url('/customers/' . $customer->id),
        ];
    }

    protected function toolGetStockInfo(array $args): array
    {
        $query = trim($args['query'] ?? '');

        $stocks = WarehouseStock::with(['product', 'productVariant', 'warehouse'])
            ->when($query, function ($q) use ($query) {
                $q->whereHas('product', fn($pq) => $pq->where('name', 'like', "%{$query}%"))
                  ->orWhereHas('productVariant', fn($vq) => $vq->where('name', 'like', "%{$query}%")->orWhere('sku', 'like', "%{$query}%"));
            })
            ->when(empty($query), function ($q) {
                $q->where('stock', '<=', 15);
            })
            ->take(15)
            ->get();

        $stockList = [];
        foreach ($stocks as $s) {
            $variant = $s->productVariant;
            $stockList[] = [
                'product' => $s->product?->name ?? 'Unknown',
                'variant' => $variant?->name ?? 'Standard',
                'sku' => $variant?->sku ?? 'N/A',
                'warehouse' => $s->warehouse?->name ?? 'Main Warehouse',
                'stock' => (float)$s->stock,
                'unit' => $variant?->unit?->name ?? 'Unit',
                'price' => (float)($variant?->price ?? 0),
                'dealer_price' => (float)($variant?->dealer_price ?? 0),
            ];
        }

        return [
            'success' => true,
            'count' => count($stockList),
            'items' => $stockList,
        ];
    }

    protected function toolGetDailySalesSummary(array $args): array
    {
        $date = $args['date'] ?? Carbon::today()->toDateString();

        $sales = Sale::whereDate('date', $date)->get();

        $totalSalesCount = $sales->count();
        $totalRevenue = $sales->sum('total');
        $totalPaid = $sales->sum('paid_amount');
        $totalDue = $sales->sum('due_amount');
        $totalWeight = $sales->sum('total_weight');

        $recentInvoices = $sales->take(5)->map(fn($s) => [
            'id' => $s->id,
            'invoice_no' => $s->invoice_no,
            'view_url' => url('/sales/' . $s->id),
            'total' => (float)$s->total,
        ])->toArray();

        return [
            'success' => true,
            'date' => $date,
            'sales_count' => $totalSalesCount,
            'total_revenue' => (float)$totalRevenue,
            'total_collected' => (float)$totalPaid,
            'total_due' => (float)$totalDue,
            'total_weight_kg' => round((float)$totalWeight, 3),
            'recent_invoices' => $recentInvoices,
        ];
    }

    protected function toolGetFinancialBalances(): array
    {
        $accounts = ChartOfAccount::where('name', 'like', '%cash%')
            ->orWhere('name', 'like', '%bank%')
            ->orWhereIn('type', ['asset', 'equity'])
            ->get();

        $accountsList = [];
        foreach ($accounts as $acc) {
            $debit = (float)JournalEntry::where('account_id', $acc->id)->where('type', 'debit')->sum('amount');
            $credit = (float)JournalEntry::where('account_id', $acc->id)->where('type', 'credit')->sum('amount');
            $opening = (float)$acc->opening_balance;

            $balance = in_array(strtolower($acc->type), ['asset', 'expense'])
                ? ($opening + $debit - $credit)
                : ($opening + $credit - $debit);

            $accountsList[] = [
                'name' => $acc->name,
                'type' => ucfirst($acc->type),
                'balance' => round($balance, 2),
            ];
        }

        $totalCustomerDue = Customer::sum('total_due');
        $totalAdvances = Customer::sum('wallet_balance');

        return [
            'success' => true,
            'accounts' => $accountsList,
            'total_customer_receivables' => (float)$totalCustomerDue,
            'total_customer_advances' => (float)$totalAdvances,
        ];
    }

    protected function toolSearchProducts(array $args): array
    {
        $query = $args['query'] ?? '';
        $products = Product::with('variants')
            ->where('name', 'like', "%{$query}%")
            ->take(8)
            ->get();

        $results = [];
        foreach ($products as $p) {
            $results[] = [
                'id' => $p->id,
                'name' => $p->name,
                'variants' => $p->variants->map(fn($v) => [
                    'id' => $v->id,
                    'name' => $v->name,
                    'price' => (float)$v->price,
                    'dealer_price' => (float)$v->dealer_price,
                    'unit_qty' => (float)$v->unit_qty,
                ])
            ];
        }

        return ['success' => true, 'products' => $results];
    }

    protected function toolSearchSales(array $args): array
    {
        $query = $args['query'] ?? '';
        $limit = min(15, (int)($args['limit'] ?? 5));

        $sales = Sale::with('customer')
            ->when($query, function ($q) use ($query) {
                $q->where('invoice_no', 'like', "%{$query}%")
                  ->orWhereHas('customer', fn($cq) => $cq->where('name', 'like', "%{$query}%")->orWhere('phone', 'like', "%{$query}%"));
            })
            ->latest()
            ->take($limit)
            ->get(['id', 'invoice_no', 'customer_id', 'date', 'total', 'paid_amount', 'due_amount', 'payment_status', 'total_weight']);

        return [
            'success' => true,
            'sales' => $sales->map(fn($s) => [
                'id' => $s->id,
                'invoice_no' => $s->invoice_no,
                'customer' => $s->customer?->name ?? 'Walk-in',
                'date' => $s->date,
                'total' => (float)$s->total,
                'due' => (float)$s->due_amount,
                'status' => ucfirst($s->payment_status),
                'view_url' => url('/sales/' . $s->id),
            ])->toArray()
        ];
    }

    protected function toolCreateCustomer(array $args): array
    {
        $name = trim($args['name'] ?? '');
        $phone = trim($args['phone'] ?? '');
        if (empty($name) || empty($phone)) {
            return ['success' => false, 'error' => 'Customer name and phone number are required.'];
        }

        $existing = Customer::where('phone', $phone)->first();
        if ($existing) {
            return [
                'success' => false,
                'error' => "A customer with phone {$phone} already exists ({$existing->name}).",
                'customer_id' => $existing->id,
                'view_url' => url('/customers/' . $existing->id),
            ];
        }

        $customerType = in_array($args['customer_type'] ?? '', ['dealer', 'special_dealer']) ? $args['customer_type'] : 'customer';
        $creditLimit = max(0, (float)($args['credit_limit'] ?? 0));
        $openingBalance = (float)($args['opening_balance'] ?? 0);
        $address = trim($args['address'] ?? '');

        $customer = Customer::create([
            'name' => $name,
            'phone' => $phone,
            'customer_type' => $customerType,
            'credit_limit' => $creditLimit,
            'address' => $address,
            'opening_balance' => $openingBalance,
            'total_due' => $openingBalance,
            'wallet_balance' => 0,
        ]);

        return [
            'success' => true,
            'customer_id' => $customer->id,
            'name' => $customer->name,
            'phone' => $customer->phone,
            'customer_type' => ucfirst($customer->customer_type),
            'credit_limit' => $customer->credit_limit,
            'opening_balance' => $customer->opening_balance,
            'view_url' => url('/customers/' . $customer->id),
        ];
    }

    protected function toolCreateSupplier(array $args): array
    {
        $name = trim($args['name'] ?? '');
        $phone = trim($args['phone'] ?? '');
        if (empty($name) || empty($phone)) {
            return ['success' => false, 'error' => 'Supplier name and phone number are required.'];
        }

        $existing = Supplier::where('phone', $phone)->first();
        if ($existing) {
            return [
                'success' => false,
                'error' => "Supplier with phone {$phone} already exists ({$existing->name}).",
                'supplier_id' => $existing->id,
                'view_url' => url('/suppliers/' . $existing->id),
            ];
        }

        $supplier = Supplier::create([
            'name' => $name,
            'phone' => $phone,
            'address' => trim($args['address'] ?? ''),
            'country' => trim($args['country'] ?? 'Bangladesh'),
            'total_payable' => max(0, (float)($args['total_payable'] ?? 0)),
        ]);

        return [
            'success' => true,
            'supplier_id' => $supplier->id,
            'name' => $supplier->name,
            'phone' => $supplier->phone,
            'country' => $supplier->country,
            'total_payable' => (float)$supplier->total_payable,
            'view_url' => url('/suppliers/' . $supplier->id),
        ];
    }

    protected function toolGetSupplierInfo(array $args): array
    {
        $supplier = $this->findSupplier($args['query'] ?? '');
        if (!$supplier) {
            return ['success' => false, 'error' => "Supplier not found matching '{$args['query']}'."];
        }

        $recentPurchases = Purchase::where('supplier_id', $supplier->id)
            ->latest('date')
            ->take(5)
            ->get(['id', 'date', 'total_amount', 'paid_amount', 'due_amount']);

        return [
            'success' => true,
            'id' => $supplier->id,
            'name' => $supplier->name,
            'phone' => $supplier->phone,
            'address' => $supplier->address,
            'country' => $supplier->country,
            'total_payable' => (float)$supplier->total_payable,
            'recent_purchases' => $recentPurchases->map(fn($p) => [
                'id' => $p->id,
                'date' => $p->date,
                'total' => (float)$p->total_amount,
                'paid' => (float)$p->paid_amount,
                'due' => (float)$p->due_amount,
                'view_url' => url('/purchases/' . $p->id),
            ])->toArray(),
            'view_url' => url('/suppliers/' . $supplier->id),
        ];
    }

    protected function toolCreatePurchase(array $args): array
    {
        $supplier = $this->findSupplier($args['supplier_query'] ?? '');
        if (!$supplier) {
            return ['success' => false, 'error' => "Supplier not found matching '{$args['supplier_query']}'."];
        }

        $warehouse = $this->findWarehouse($args['warehouse_query'] ?? '');
        if (!$warehouse) {
            $warehouse = Warehouse::first();
        }
        if (!$warehouse) {
            return ['success' => false, 'error' => 'No warehouse found in the system.'];
        }

        $items = $args['items'] ?? [];
        if (empty($items)) {
            return ['success' => false, 'error' => 'At least one item is required for the purchase.'];
        }

        DB::beginTransaction();
        try {
            $parsedItems = [];
            $totalCost = 0;

            foreach ($items as $item) {
                $variant = $this->findProductVariant($item['product_query'] ?? '');
                if (!$variant) {
                    throw new Exception("Product or variant '{$item['product_query']}' not found.");
                }
                $qty = (float)($item['qty'] ?? 0);
                $unitCost = (float)($item['unit_cost'] ?? $variant->cost_price ?? 0);
                if ($qty <= 0) {
                    throw new Exception("Invalid quantity for product {$variant->name}.");
                }
                $lineTotal = $qty * $unitCost;
                $totalCost += $lineTotal;

                $parsedItems[] = [
                    'variant' => $variant,
                    'qty' => $qty,
                    'unit_cost' => $unitCost,
                    'line_total' => $lineTotal,
                ];
            }

            $paidAmount = min($totalCost, max(0, (float)($args['paid_amount'] ?? 0)));
            $dueAmount = max(0, $totalCost - $paidAmount);

            $purchase = Purchase::create([
                'purchase_no' => 'PUR-' . date('Ymd') . '-' . strtoupper(Str::random(4)),
                'supplier_id' => $supplier->id,
                'warehouse_id' => $warehouse->id,
                'date' => Carbon::today()->toDateString(),
                'purchase_type' => in_array($args['purchase_type'] ?? '', ['imported', 'local']) ? $args['purchase_type'] : 'local',
                'total_amount' => $totalCost,
                'paid_amount' => $paidAmount,
                'due_amount' => $dueAmount,
                'payment_status' => $dueAmount <= 0 ? 'paid' : ($paidAmount > 0 ? 'partial' : 'due'),
                'created_by' => auth()->id() ?? 1,
            ]);

            foreach ($parsedItems as $pItem) {
                $v = $pItem['variant'];
                $q = $pItem['qty'];
                $c = $pItem['unit_cost'];

                PurchaseItem::create([
                    'purchase_id' => $purchase->id,
                    'product_variant_id' => $v->id,
                    'product_id' => $v->product_id,
                    'qty' => $q,
                    'unit_cost' => $c,
                    'total_cost' => $pItem['line_total'],
                ]);

                // Create Batch and increment warehouse stock
                Batch::create([
                    'batch_no' => 'BAT-' . strtoupper(Str::random(6)),
                    'product_variant_id' => $v->id,
                    'warehouse_id' => $warehouse->id,
                    'purchase_id' => $purchase->id,
                    'cost_per_unit' => $c,
                    'initial_qty' => $q,
                    'remaining_qty' => $q,
                    'status' => 'active',
                ]);

                // Update WarehouseStock
                $ws = WarehouseStock::firstOrCreate(
                    ['warehouse_id' => $warehouse->id, 'product_id' => $v->product_id, 'product_variant_id' => $v->id],
                    ['stock' => 0]
                );
                $ws->stock += $q;
                $ws->save();
            }

            // Update Supplier Payables if any due remains
            if ($dueAmount > 0) {
                $supplier->total_payable += $dueAmount;
                $supplier->save();
            }

            // Accounting Entries
            $inventoryAcc = ChartOfAccount::firstOrCreate(['name' => 'Inventory (Raw)', 'type' => 'asset']);
            $apAcc = ChartOfAccount::firstOrCreate(['name' => 'Accounts Payable', 'type' => 'liability']);
            $cashAcc = ChartOfAccount::where('name', 'like', '%' . ($args['payment_method'] ?? 'cash') . '%')->first()
                ?? ChartOfAccount::firstOrCreate(['name' => 'Cash', 'type' => 'asset']);

            $journal = Journal::create([
                'journal_no' => 'JNL-' . strtoupper(Str::random(6)),
                'date' => Carbon::today()->toDateString(),
                'reference_type' => Purchase::class,
                'reference_id' => $purchase->id,
                'notes' => "Purchase {$purchase->purchase_no} from {$supplier->name}",
                'created_by' => auth()->id() ?? 1,
            ]);

            // Debit Inventory
            JournalEntry::create([
                'journal_id' => $journal->id,
                'account_id' => $inventoryAcc->id,
                'type' => 'debit',
                'amount' => $totalCost,
            ]);

            // Credit Cash for paid portion
            if ($paidAmount > 0) {
                JournalEntry::create([
                    'journal_id' => $journal->id,
                    'account_id' => $cashAcc->id,
                    'type' => 'credit',
                    'amount' => $paidAmount,
                ]);
            }

            // Credit Accounts Payable for due portion
            if ($dueAmount > 0) {
                JournalEntry::create([
                    'journal_id' => $journal->id,
                    'account_id' => $apAcc->id,
                    'type' => 'credit',
                    'amount' => $dueAmount,
                ]);
            }

            DB::commit();

            return [
                'success' => true,
                'purchase_id' => $purchase->id,
                'purchase_no' => $purchase->purchase_no,
                'supplier' => $supplier->name,
                'warehouse' => $warehouse->name,
                'total_amount' => $totalCost,
                'paid_amount' => $paidAmount,
                'due_amount' => $dueAmount,
                'items_count' => count($parsedItems),
                'view_url' => url('/purchases/' . $purchase->id),
            ];
        } catch (Exception $e) {
            DB::rollBack();
            return ['success' => false, 'error' => $e->getMessage()];
        }
    }

    protected function toolRecordSupplierPayment(array $args): array
    {
        $supplier = $this->findSupplier($args['supplier_query'] ?? '');
        if (!$supplier) {
            return ['success' => false, 'error' => "Supplier not found matching '{$args['supplier_query']}'."];
        }

        $amount = (float)($args['amount'] ?? 0);
        if ($amount <= 0) {
            return ['success' => false, 'error' => 'Payment amount must be greater than zero.'];
        }

        DB::beginTransaction();
        try {
            $paymentMethodQuery = $args['payment_method'] ?? 'cash';
            $cashAcc = ChartOfAccount::where('name', 'like', "%{$paymentMethodQuery}%")->first()
                ?? ChartOfAccount::firstOrCreate(['name' => 'Cash', 'type' => 'asset']);
            $apAcc = ChartOfAccount::firstOrCreate(['name' => 'Accounts Payable', 'type' => 'liability']);

            $previousPayable = (float)$supplier->total_payable;
            $supplier->total_payable = max(0, $supplier->total_payable - $amount);
            $supplier->save();

            $voucherNo = 'SPV-' . date('Ymd') . '-' . strtoupper(Str::random(4));
            $journal = Journal::create([
                'journal_no' => 'JNL-' . strtoupper(Str::random(6)),
                'date' => Carbon::today()->toDateString(),
                'reference_type' => Supplier::class,
                'reference_id' => $supplier->id,
                'notes' => "Supplier payment {$voucherNo} to {$supplier->name}: " . ($args['notes'] ?? ''),
                'created_by' => auth()->id() ?? 1,
            ]);

            JournalEntry::create([
                'journal_id' => $journal->id,
                'account_id' => $apAcc->id,
                'type' => 'debit',
                'amount' => $amount,
            ]);

            JournalEntry::create([
                'journal_id' => $journal->id,
                'account_id' => $cashAcc->id,
                'type' => 'credit',
                'amount' => $amount,
            ]);

            DB::commit();

            return [
                'success' => true,
                'voucher_no' => $voucherNo,
                'supplier' => $supplier->name,
                'amount_paid' => $amount,
                'payment_method' => $cashAcc->name,
                'previous_payable' => $previousPayable,
                'remaining_payable' => (float)$supplier->total_payable,
                'view_url' => url('/suppliers/' . $supplier->id),
            ];
        } catch (Exception $e) {
            DB::rollBack();
            return ['success' => false, 'error' => $e->getMessage()];
        }
    }

    protected function toolCreateBalanceTransfer(array $args): array
    {
        $fromName = trim($args['from_account'] ?? '');
        $toName = trim($args['to_account'] ?? '');
        $amount = (float)($args['amount'] ?? 0);

        if (empty($fromName) || empty($toName) || $amount <= 0) {
            return ['success' => false, 'error' => 'Source account, destination account, and positive amount are required.'];
        }

        $fromAcc = ChartOfAccount::where('name', 'like', "%{$fromName}%")->first();
        $toAcc = ChartOfAccount::where('name', 'like', "%{$toName}%")->first();

        if (!$fromAcc) return ['success' => false, 'error' => "Source account matching '{$fromName}' not found."];
        if (!$toAcc) return ['success' => false, 'error' => "Destination account matching '{$toName}' not found."];
        if ($fromAcc->id === $toAcc->id) {
            return ['success' => false, 'error' => 'Source and destination accounts must be different.'];
        }

        DB::beginTransaction();
        try {
            $transferNo = 'TRF-' . strtoupper(Str::random(6));
            $transfer = BalanceTransfer::create([
                'transfer_no' => $transferNo,
                'date' => Carbon::today()->toDateString(),
                'from_account_id' => $fromAcc->id,
                'to_account_id' => $toAcc->id,
                'amount' => $amount,
                'reference' => 'AI Transfer: ' . ($args['notes'] ?? ''),
                'notes' => $args['notes'] ?? null,
                'created_by' => auth()->id() ?? 1,
            ]);

            $journal = Journal::create([
                'journal_no' => 'JNL-' . strtoupper(Str::random(6)),
                'date' => Carbon::today()->toDateString(),
                'reference_type' => BalanceTransfer::class,
                'reference_id' => $transfer->id,
                'notes' => "Balance Transfer {$transferNo}: {$fromAcc->name} -> {$toAcc->name}",
                'created_by' => auth()->id() ?? 1,
            ]);

            JournalEntry::create([
                'journal_id' => $journal->id,
                'account_id' => $toAcc->id,
                'type' => 'debit',
                'amount' => $amount,
            ]);

            JournalEntry::create([
                'journal_id' => $journal->id,
                'account_id' => $fromAcc->id,
                'type' => 'credit',
                'amount' => $amount,
            ]);

            DB::commit();

            return [
                'success' => true,
                'transfer_no' => $transferNo,
                'from_account' => $fromAcc->name,
                'to_account' => $toAcc->name,
                'amount' => $amount,
                'view_url' => url('/balance-transfers'),
            ];
        } catch (Exception $e) {
            DB::rollBack();
            return ['success' => false, 'error' => $e->getMessage()];
        }
    }

    protected function toolCreateStockTransfer(array $args): array
    {
        $fromWh = $this->findWarehouse($args['from_warehouse'] ?? '');
        $toWh = $this->findWarehouse($args['to_warehouse'] ?? '');

        if (!$fromWh) return ['success' => false, 'error' => "Source warehouse '{$args['from_warehouse']}' not found."];
        if (!$toWh) return ['success' => false, 'error' => "Destination warehouse '{$args['to_warehouse']}' not found."];
        if ($fromWh->id === $toWh->id) {
            return ['success' => false, 'error' => 'Source and destination warehouses must be different.'];
        }

        $items = $args['items'] ?? [];
        if (empty($items)) {
            return ['success' => false, 'error' => 'At least one item is required for stock transfer.'];
        }

        DB::beginTransaction();
        try {
            $transfer = StockTransfer::create([
                'transfer_no' => 'TRF-' . strtoupper(Str::random(6)),
                'from_warehouse_id' => $fromWh->id,
                'to_warehouse_id' => $toWh->id,
                'status' => 'draft',
                'created_by' => auth()->id() ?? 1,
            ]);

            $transferredItems = [];
            foreach ($items as $item) {
                $variant = $this->findProductVariant($item['product_query'] ?? '');
                if (!$variant) {
                    throw new Exception("Product variant '{$item['product_query']}' not found.");
                }
                $qty = (float)($item['qty'] ?? 0);
                if ($qty <= 0) {
                    throw new Exception("Invalid quantity for '{$variant->name}'.");
                }

                StockTransferItem::create([
                    'stock_transfer_id' => $transfer->id,
                    'product_variant_id' => $variant->id,
                    'batch_id' => null,
                    'qty' => $qty,
                ]);

                $transferredItems[] = [
                    'name' => $variant->name,
                    'qty' => $qty,
                ];
            }

            DB::commit();

            return [
                'success' => true,
                'transfer_no' => $transfer->transfer_no,
                'from_warehouse' => $fromWh->name,
                'to_warehouse' => $toWh->name,
                'items' => $transferredItems,
                'status' => 'Draft (Ready to send)',
                'view_url' => url('/stock-transfers/' . $transfer->id),
            ];
        } catch (Exception $e) {
            DB::rollBack();
            return ['success' => false, 'error' => $e->getMessage()];
        }
    }

    protected function toolCreateStockAdjustment(array $args): array
    {
        $warehouse = $this->findWarehouse($args['warehouse_query'] ?? '') ?? Warehouse::first();
        if (!$warehouse) {
            return ['success' => false, 'error' => 'Warehouse not found.'];
        }

        $variant = $this->findProductVariant($args['product_query'] ?? '');
        if (!$variant) {
            return ['success' => false, 'error' => "Product variant '{$args['product_query']}' not found."];
        }

        $qty = (float)($args['qty'] ?? 0);
        if ($qty <= 0) {
            return ['success' => false, 'error' => 'Adjustment quantity must be greater than zero.'];
        }

        $type = in_array(strtolower($args['type'] ?? ''), ['increase', 'plus']) ? 'increase' : 'decrease';
        $reason = trim($args['reason'] ?? 'Damage/Adjustment');

        DB::beginTransaction();
        try {
            $ws = WarehouseStock::firstOrCreate(
                ['warehouse_id' => $warehouse->id, 'product_id' => $variant->product_id, 'product_variant_id' => $variant->id],
                ['stock' => 0]
            );

            if ($type === 'increase') {
                $ws->stock += $qty;
            } else {
                $ws->stock = max(0, $ws->stock - $qty);
            }
            $ws->save();

            $adjustment = StockAdjustment::create([
                'warehouse_id' => $warehouse->id,
                'product_id' => $variant->product_id,
                'product_variant_id' => $variant->id,
                'type' => $type,
                'qty' => $qty,
                'reason' => $reason,
                'status' => 'approved',
                'created_by' => auth()->id() ?? 1,
                'approved_by' => auth()->id() ?? 1,
            ]);

            if ($type === 'decrease') {
                $costPerUnit = (float)($variant->cost_price ?? ($variant->price * 0.7));
                $lossAmount = $qty * $costPerUnit;

                if ($lossAmount > 0) {
                    $spoilageAcc = ChartOfAccount::firstOrCreate(['name' => 'Spoilage & Damage Expense', 'type' => 'expense']);
                    $invAcc = ChartOfAccount::firstOrCreate(['name' => 'Inventory (Finished)', 'type' => 'asset']);

                    $journal = Journal::create([
                        'journal_no' => 'JNL-' . strtoupper(Str::random(6)),
                        'date' => Carbon::today()->toDateString(),
                        'reference_type' => StockAdjustment::class,
                        'reference_id' => $adjustment->id,
                        'notes' => "Stock Adjustment (Damage/Wastage): {$qty} of {$variant->name}",
                        'created_by' => auth()->id() ?? 1,
                    ]);

                    JournalEntry::create([
                        'journal_id' => $journal->id,
                        'account_id' => $spoilageAcc->id,
                        'type' => 'debit',
                        'amount' => $lossAmount,
                    ]);

                    JournalEntry::create([
                        'journal_id' => $journal->id,
                        'account_id' => $invAcc->id,
                        'type' => 'credit',
                        'amount' => $lossAmount,
                    ]);
                }
            }

            DB::commit();

            return [
                'success' => true,
                'adjustment_id' => $adjustment->id,
                'type' => ucfirst($type),
                'product' => $variant->name,
                'warehouse' => $warehouse->name,
                'qty' => $qty,
                'new_stock' => (float)$ws->stock,
                'reason' => $reason,
                'view_url' => url('/stock-adjustments'),
            ];
        } catch (Exception $e) {
            DB::rollBack();
            return ['success' => false, 'error' => $e->getMessage()];
        }
    }

    protected function toolPayEmployeeSalary(array $args): array
    {
        $employee = $this->findUser($args['employee_query'] ?? '');
        if (!$employee) {
            return ['success' => false, 'error' => "Employee not found matching '{$args['employee_query']}'."];
        }

        $amount = (float)($args['amount'] ?? 0);
        if ($amount <= 0) {
            return ['success' => false, 'error' => 'Salary payment amount must be greater than zero.'];
        }

        $paymentMonth = !empty($args['payment_month']) ? $args['payment_month'] : Carbon::today()->format('Y-m');
        $paymentType = in_array($args['payment_type'] ?? '', ['full', 'partial', 'advance']) ? $args['payment_type'] : 'full';

        DB::beginTransaction();
        try {
            $paymentMethodQuery = $args['payment_method'] ?? 'cash';
            $cashAcc = ChartOfAccount::where('name', 'like', "%{$paymentMethodQuery}%")->first()
                ?? ChartOfAccount::firstOrCreate(['name' => 'Cash', 'type' => 'asset']);

            $salaryExpenseAcc = ChartOfAccount::firstOrCreate(
                ['name' => 'Salary & Wages Expense'],
                ['type' => 'expense']
            );
            $salaryAdvanceAcc = ChartOfAccount::firstOrCreate(
                ['name' => 'Salary Advance'],
                ['type' => 'asset']
            );

            $targetAcc = ($paymentType === 'advance') ? $salaryAdvanceAcc : $salaryExpenseAcc;

            $salaryPayment = SalaryPayment::create([
                'user_id' => $employee->id,
                'payment_type' => $paymentType,
                'payment_month' => $paymentMonth,
                'payment_date' => Carbon::today()->toDateString(),
                'amount' => $amount,
                'payment_method_id' => $cashAcc->id,
                'notes' => 'AI Paid: ' . ($args['notes'] ?? ''),
                'created_by' => auth()->id() ?? 1,
            ]);

            $journal = Journal::create([
                'journal_no' => 'JNL-' . strtoupper(Str::random(6)),
                'date' => Carbon::today()->toDateString(),
                'reference_type' => SalaryPayment::class,
                'reference_id' => $salaryPayment->id,
                'notes' => "Salary payment for {$employee->name} ({$paymentMonth})",
                'created_by' => auth()->id() ?? 1,
            ]);

            JournalEntry::create([
                'journal_id' => $journal->id,
                'account_id' => $targetAcc->id,
                'type' => 'debit',
                'amount' => $amount,
            ]);

            JournalEntry::create([
                'journal_id' => $journal->id,
                'account_id' => $cashAcc->id,
                'type' => 'credit',
                'amount' => $amount,
            ]);

            DB::commit();

            return [
                'success' => true,
                'employee' => $employee->name,
                'designation' => $employee->designation ?? 'Staff',
                'amount' => $amount,
                'payment_month' => $paymentMonth,
                'payment_type' => ucfirst($paymentType),
                'paid_from' => $cashAcc->name,
                'view_url' => url('/salary/' . $employee->id),
            ];
        } catch (Exception $e) {
            DB::rollBack();
            return ['success' => false, 'error' => $e->getMessage()];
        }
    }

    protected function toolGetEmployeeInfo(array $args): array
    {
        $employee = $this->findUser($args['query'] ?? '');
        if (!$employee) {
            return ['success' => false, 'error' => "Employee not found matching '{$args['query']}'."];
        }

        $payments = SalaryPayment::where('user_id', $employee->id)
            ->latest('payment_date')
            ->take(5)
            ->get(['payment_month', 'payment_date', 'payment_type', 'amount']);

        return [
            'success' => true,
            'id' => $employee->id,
            'name' => $employee->name,
            'email' => $employee->email,
            'phone' => $employee->phone ?? 'N/A',
            'designation' => $employee->designation ?? 'Staff',
            'basic_salary' => (float)($employee->basic_salary ?? 0),
            'join_date' => $employee->join_date ? Carbon::parse($employee->join_date)->format('Y-m-d') : 'N/A',
            'recent_payments' => $payments->map(fn($p) => [
                'month' => $p->payment_month,
                'date' => $p->payment_date,
                'type' => ucfirst($p->payment_type),
                'amount' => (float)$p->amount,
            ])->toArray(),
            'view_url' => url('/salary/' . $employee->id),
        ];
    }

    protected function toolCreateDatabaseBackup(array $args): array
    {
        try {
            $backupService = new DatabaseBackupService();
            $customName = !empty($args['custom_name']) ? $args['custom_name'] : 'ai_backup';
            $backup = $backupService->createBackup($customName, true);

            return [
                'success' => true,
                'filename' => $backup['filename'],
                'size' => $backup['formatted_size'],
                'created_at' => Carbon::now()->format('Y-m-d H:i:s'),
                'download_url' => url('/backups/' . $backup['filename'] . '/download'),
                'view_url' => url('/backups'),
            ];
        } catch (Exception $e) {
            return ['success' => false, 'error' => $e->getMessage()];
        }
    }

    protected function toolGetExecutiveDashboardSummary(array $args): array
    {
        $period = strtolower($args['period'] ?? 'today');
        $today = Carbon::today()->toDateString();
        $startOfMonth = Carbon::today()->startOfMonth()->toDateString();

        $salesQuery = Sale::query();
        $expenseQuery = Expense::query();

        if ($period === 'this_month') {
            $salesQuery->whereDate('date', '>=', $startOfMonth);
            $expenseQuery->whereDate('date', '>=', $startOfMonth);
            $label = "This Month (" . date('F Y') . ")";
        } elseif ($period === 'all_time') {
            $label = "All Time";
        } else {
            $salesQuery->whereDate('date', $today);
            $expenseQuery->whereDate('date', $today);
            $label = "Today (" . date('d M Y') . ")";
        }

        $salesCount = $salesQuery->count();
        $totalRevenue = (float)$salesQuery->sum('total');
        $collectedRevenue = (float)$salesQuery->sum('paid_amount');
        $newDues = (float)$salesQuery->sum('due_amount');
        $totalExpenses = (float)$expenseQuery->sum('amount');
        $netProfit = $totalRevenue - $totalExpenses;

        // Cash & Bank balances
        $accounts = ChartOfAccount::where('name', 'like', '%cash%')
            ->orWhere('name', 'like', '%bank%')
            ->orWhere('is_payment_method', true)
            ->get();

        $liquidAssets = 0;
        $accountsBreakdown = [];
        foreach ($accounts as $acc) {
            $debit = (float)JournalEntry::where('account_id', $acc->id)->where('type', 'debit')->sum('amount');
            $credit = (float)JournalEntry::where('account_id', $acc->id)->where('type', 'credit')->sum('amount');
            $opening = (float)$acc->opening_balance;
            $bal = $opening + $debit - $credit;
            $liquidAssets += $bal;
            if ($bal != 0) {
                $accountsBreakdown[] = ['name' => $acc->name, 'balance' => round($bal, 2)];
            }
        }

        $totalReceivables = (float)Customer::sum('total_due');
        $totalPayables = (float)Supplier::sum('total_payable');

        // Low stock items (< 15 units)
        $lowStocks = WarehouseStock::with('productVariant')
            ->where('stock', '<', 15)
            ->take(6)
            ->get()
            ->map(fn($ws) => [
                'product' => $ws->productVariant->name ?? 'Unknown',
                'stock' => (float)$ws->stock,
            ])->toArray();

        return [
            'success' => true,
            'period' => $label,
            'sales_count' => $salesCount,
            'total_revenue' => $totalRevenue,
            'collected_revenue' => $collectedRevenue,
            'new_dues' => $newDues,
            'total_expenses' => $totalExpenses,
            'net_profit' => $netProfit,
            'liquid_assets' => round($liquidAssets, 2),
            'accounts' => $accountsBreakdown,
            'total_customer_receivables' => $totalReceivables,
            'total_supplier_payables' => $totalPayables,
            'low_stock_items' => $lowStocks,
        ];
    }

    // ==========================================
    // HELPERS
    // ==========================================

    protected function findCustomer(string $query): ?Customer
    {
        $query = trim($query);
        if (empty($query)) return null;

        if (is_numeric($query)) {
            $c = Customer::find((int)$query);
            if ($c) return $c;
        }

        return Customer::where('phone', $query)
            ->orWhere('name', 'like', "%{$query}%")
            ->orWhere('company_name', 'like', "%{$query}%")
            ->first();
    }

    protected function findSupplier(string $query): ?Supplier
    {
        $query = trim($query);
        if (empty($query)) return null;

        if (is_numeric($query)) {
            $s = Supplier::find((int)$query);
            if ($s) return $s;
        }

        return Supplier::where('phone', $query)
            ->orWhere('name', 'like', "%{$query}%")
            ->first();
    }

    protected function findWarehouse(string $query): ?Warehouse
    {
        $query = trim($query);
        if (empty($query)) return Warehouse::first();

        if (is_numeric($query)) {
            $w = Warehouse::find((int)$query);
            if ($w) return $w;
        }

        return Warehouse::where('name', 'like', "%{$query}%")->first() ?? Warehouse::first();
    }

    protected function findUser(string $query): ?User
    {
        $query = trim($query);
        if (empty($query)) return null;

        if (is_numeric($query)) {
            $u = User::find((int)$query);
            if ($u) return $u;
        }

        return User::where('email', $query)
            ->orWhere('name', 'like', "%{$query}%")
            ->first();
    }

    protected function findProductVariant(string $query): ?ProductVariant
    {
        $query = trim($query);
        if (empty($query)) return null;

        if (is_numeric($query)) {
            $v = ProductVariant::find((int)$query);
            if ($v) return $v;
        }

        // Search variant name or SKU
        $variant = ProductVariant::with('product')
            ->where('sku', $query)
            ->orWhere('name', 'like', "%{$query}%")
            ->first();

        if ($variant) return $variant;

        // Search product name then pick first variant
        $product = Product::with('variants')
            ->where('name', 'like', "%{$query}%")
            ->first();

        return $product?->variants->first();
    }
}
