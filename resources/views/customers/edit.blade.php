@extends('layouts.vertical', ['page_title' => 'Edit Customer', 'mode' => $mode ?? '', 'demo' => $demo ?? ''])

@section('css')
@endsection

@section('content')
    <div class="container-fluid">
         <div class="row">
            <div class="col-12">
                <div class="page-title-box justify-content-between d-flex align-items-md-center flex-md-row flex-column">
                    <h4 class="page-title">Edit Customer</h4>
                    <ol class="breadcrumb m-0">
                        <li class="breadcrumb-item"><a href="{{ route('home') }}">ERP</a></li>
                        <li class="breadcrumb-item"><a href="{{ route('customers.index') }}">Customers</a></li>
                        <li class="breadcrumb-item active">Edit</li>
                    </ol>
                </div>
            </div>
         </div>

         <div class="row">
             <div class="col-lg-8">
                 <div class="card">
                     <div class="card-body">
                         <h4 class="header-title mb-3">Update Customer Information</h4>

                         @if ($errors->any())
                             <div class="alert alert-danger">
                                 <ul class="mb-0">
                                     @foreach ($errors->all() as $error)
                                         <li>{{ $error }}</li>
                                     @endforeach
                                 </ul>
                             </div>
                         @endif

                         <form action="{{ route('customers.update', $customer->id) }}" method="POST">
                             @csrf
                             @method('PUT')

                             <div class="row">
                                 <div class="col-md-6 mb-3">
                                     <label for="name" class="form-label">Customer Name <span class="text-danger">*</span></label>
                                     <input type="text" id="name" name="name" class="form-control" value="{{ old('name', $customer->name) }}" required>
                                 </div>

                                 <div class="col-md-6 mb-3">
                                     <label for="phone" class="form-label">Phone <span class="text-danger">*</span></label>
                                     <input type="text" id="phone" name="phone" class="form-control" value="{{ old('phone', $customer->phone) }}" required>
                                 </div>
                             </div>

                             <div class="row">
                                 <div class="col-md-6 mb-3">
                                     <label for="email" class="form-label">Email</label>
                                     <input type="email" id="email" name="email" class="form-control" value="{{ old('email', $customer->email) }}">
                                 </div>
                                 <div class="col-md-6 mb-3">
                                     <label for="customer_type" class="form-label">Customer Type</label>
                                     <select id="customer_type" name="customer_type" class="form-control">
                                         <option value="customer" {{ old('customer_type', $customer->customer_type) == 'customer' ? 'selected' : '' }}>Customer</option>
                                         <option value="dealer" {{ old('customer_type', $customer->customer_type) == 'dealer' ? 'selected' : '' }}>Dealer</option>
                                         <option value="special_dealer" {{ old('customer_type', $customer->customer_type) == 'special_dealer' ? 'selected' : '' }}>Special Dealer</option>
                                     </select>
                                 </div>
                             </div>

                             <div class="row">
                                 <div class="col-md-6 mb-3">
                                     <label for="district" class="form-label">District</label>
                                     <select id="district" name="district" class="form-control" data-toggle="select2" data-allow-clear="true" data-placeholder="— Select District —">
                                         <option value="">— Select District —</option>
                                         @foreach($districts as $district)
                                             <option value="{{ $district }}" {{ old('district', $customer->district) == $district ? 'selected' : '' }}>{{ $district }}</option>
                                         @endforeach
                                     </select>
                                 </div>
                                 <div class="col-md-6 mb-3">
                                     <label for="company" class="form-label">Company</label>
                                     <input type="text" id="company" name="company" class="form-control" placeholder="e.g. ABC Traders" value="{{ old('company', $customer->company) }}">
                                 </div>
                             </div>

                             <div class="mb-3">
                                 <label for="address" class="form-label">Address *</label>
                                 <textarea id="address" name="address" class="form-control" rows="3" required>{{ old('address', $customer->address) }}</textarea>
                             </div>

                             <div class="row">
                                 <div class="col-md-3 mb-3">
                                     <label for="credit_limit" class="form-label">Credit Limit (in TK)</label>
                                     <input type="number" step="1" id="credit_limit" name="credit_limit" class="form-control" value="{{ old('credit_limit', $customer->credit_limit) }}">
                                 </div>
                                 <div class="col-md-3 mb-3">
                                     <label for="opening_balance" class="form-label">Opening Balance (in TK)</label>
                                     <input type="number" step="1" id="opening_balance" name="opening_balance" class="form-control" value="{{ old('opening_balance', $customer->opening_balance) }}">
                                 </div>
                                 <div class="col-md-3 mb-3">
                                     <label for="opening_balance_date" class="form-label">Opening Balance Date</label>
                                     <input type="date" id="opening_balance_date" name="opening_balance_date" class="form-control" value="{{ old('opening_balance_date', $customer->opening_balance_date ? \Carbon\Carbon::parse($customer->opening_balance_date)->format('Y-m-d') : ($customer->opening_balance > 0 ? '2026-05-20' : '')) }}">
                                 </div>
                                 <div class="col-md-3 mb-3">
                                     <label for="total_due" class="form-label">Total Due (Current)</label>
                                     <input type="text" id="total_due" class="form-control" value="{{ $customer->total_due }}" disabled>
                                     <small class="text-muted">Auto calculated.</small>
                                 </div>
                             </div>

                             <hr class="my-4">
                             
                             <h5 class="mb-3 text-uppercase bg-light p-2"><i class="ri-lock-password-line me-1"></i> Authentication</h5>

                             <div class="mb-3">
                                 <label for="password" class="form-label">New Password</label>
                                 <input type="password" id="password" name="password" class="form-control" placeholder="Leave blank to keep unchanged">
                                 <small class="text-muted">Enter a new password if you want to reset the customer's password.</small>
                             </div>

                             <div class="mt-4">
                                 <button type="submit" class="btn btn-primary me-1">Update Customer</button>
                                 <a href="{{ route('customers.index') }}" class="btn btn-light">Cancel</a>
                             </div>
                         </form>
                     </div>
                 </div>
             </div>
         </div>
    </div>
@endsection

@section('script')
<script>
    document.addEventListener('DOMContentLoaded', function() {
        // District select2 is auto-initialized via data-toggle="select2"
    });
</script>
@endsection
