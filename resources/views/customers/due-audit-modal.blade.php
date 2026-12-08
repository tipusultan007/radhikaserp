<!-- Audit & Fix Due Discrepancies Modal -->
<div class="modal fade" id="modalDueAudit" tabindex="-1" aria-labelledby="modalDueAuditLabel" aria-hidden="true" data-bs-backdrop="static">
    <div class="modal-dialog modal-xl modal-dialog-scrollable">
        <div class="modal-content border-0 shadow-lg">
            <div class="modal-header bg-warning text-dark py-2 px-3">
                <h5 class="modal-title d-flex align-items-center fw-bold" id="modalDueAuditLabel">
                    <i class="ri-scales-3-line fs-4 me-2"></i>
                    Customer Due Balance Discrepancy Auditor & 1-Click Repair
                </h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <div class="modal-body p-3">
                <!-- Loading State -->
                <div id="auditLoadingState" class="text-center py-5">
                    <div class="spinner-border text-primary mb-3" style="width: 3rem; height: 3rem;" role="status">
                        <span class="visually-hidden">Loading...</span>
                    </div>
                    <h5 class="text-dark fw-bold">Auditing Customers Ledger Statements & Profile Dues...</h5>
                    <p class="text-muted small">Checking for missing sales journals, un-synced balances, and ledger discrepancies.</p>
                </div>

                <!-- Content State -->
                <div id="auditContentState" style="display: none;">
                    <div id="auditSummaryContainer" class="mb-3"></div>
                    <div class="table-responsive">
                        <table class="table table-bordered table-hover align-middle mb-0 font-13" id="auditTable">
                            <thead class="table-light">
                                <tr>
                                    <th>Customer</th>
                                    <th>Contact Info</th>
                                    <th class="text-end text-danger">Profile Due</th>
                                    <th class="text-end text-primary">Ledger Closing Due</th>
                                    <th class="text-end text-warning">Discrepancy</th>
                                    <th>Diagnosis / Root Cause</th>
                                    <th class="text-center" style="width: 140px;">Action</th>
                                </tr>
                            </thead>
                            <tbody id="auditTableBody"></tbody>
                        </table>
                    </div>
                </div>
            </div>
            <div class="modal-footer py-2 bg-light d-flex justify-content-between">
                <button type="button" class="btn btn-secondary btn-sm" id="btnRescanAudit">
                    <i class="ri-refresh-line me-1"></i> Rescan
                </button>
                <div class="d-flex gap-2">
                    <button type="button" class="btn btn-danger btn-sm" id="btnFixAllDueModal" style="display: none;">
                        <i class="ri-magic-line me-1"></i> Fix All Discrepancies (1-Click)
                    </button>
                    <button type="button" class="btn btn-light btn-sm" data-bs-dismiss="modal">Close</button>
                </div>
            </div>
        </div>
    </div>
</div>

<script>
document.addEventListener('DOMContentLoaded', function () {
    const modalDueAudit = document.getElementById('modalDueAudit');
    const auditLoadingState = document.getElementById('auditLoadingState');
    const auditContentState = document.getElementById('auditContentState');
    const auditSummaryContainer = document.getElementById('auditSummaryContainer');
    const auditTableBody = document.getElementById('auditTableBody');
    const btnFixAllDueModal = document.getElementById('btnFixAllDueModal');
    const btnRescanAudit = document.getElementById('btnRescanAudit');

    if (!modalDueAudit) return;

    function loadAuditDiscrepancies() {
        auditLoadingState.style.display = 'block';
        auditContentState.style.display = 'none';
        btnFixAllDueModal.style.display = 'none';

        fetch("{{ route('customers.due-audit') }}", {
            headers: { 'Accept': 'application/json' }
        })
        .then(res => res.json())
        .then(res => {
            auditLoadingState.style.display = 'none';
            auditContentState.style.display = 'block';

            if (!res.success || res.count === 0) {
                auditSummaryContainer.innerHTML = `
                    <div class="alert alert-success d-flex align-items-center mb-0">
                        <i class="ri-checkbox-circle-fill fs-2 me-3"></i>
                        <div>
                            <h5 class="alert-heading mb-1 fw-bold">All Clear! No Discrepancies Found</h5>
                            <p class="mb-0">Every customer's profile due perfectly matches their ledger closing balance, and all sales journals are intact.</p>
                        </div>
                    </div>
                `;
                document.getElementById('auditTable').style.display = 'none';
                return;
            }

            document.getElementById('auditTable').style.display = 'table';
            btnFixAllDueModal.style.display = 'inline-block';

            auditSummaryContainer.innerHTML = `
                <div class="alert alert-warning border border-warning shadow-none mb-0 d-flex justify-content-between align-items-center flex-wrap gap-2">
                    <div>
                        <h6 class="alert-heading mb-1 fw-bold text-dark"><i class="ri-alert-line me-1 text-warning"></i> Due Discrepancies Detected</h6>
                        <span class="font-13">Found <strong>${res.count}</strong> customer(s) whose Profile Total Due and Ledger Closing Due are out of sync.</span>
                    </div>
                    <span class="badge bg-danger fs-6">${res.count} Issue${res.count > 1 ? 's' : ''}</span>
                </div>
            `;

            let rows = '';
            res.discrepancies.forEach(item => {
                const diffBadge = item.difference > 0 
                    ? `<span class="badge bg-danger-subtle text-danger font-13">+৳${Math.abs(item.difference).toLocaleString()}</span>`
                    : `<span class="badge bg-info-subtle text-info font-13">-৳${Math.abs(item.difference).toLocaleString()}</span>`;

                rows += `
                    <tr id="audit-row-${item.customer_id}">
                        <td>
                            <a href="/customers/${item.customer_id}" target="_blank" class="fw-bold text-dark text-decoration-none">
                                <i class="ri-user-line text-primary me-1"></i>${item.customer_name}
                            </a>
                            <small class="d-block text-muted">Customer ID: #${item.customer_id}</small>
                        </td>
                        <td>
                            <div class="small"><i class="ri-phone-line text-muted me-1"></i>${item.phone}</div>
                            ${item.company && item.company !== '—' ? `<small class="badge bg-light text-secondary border font-11">${item.company}</small>` : ''}
                        </td>
                        <td class="text-end fw-bold text-danger">৳${item.profile_due.toLocaleString()}</td>
                        <td class="text-end fw-bold text-primary">৳${item.ledger_closing.toLocaleString()}</td>
                        <td class="text-end">${diffBadge}</td>
                        <td>
                            <div class="small text-secondary">${item.diagnosis}</div>
                        </td>
                        <td class="text-center" id="audit-action-${item.customer_id}">
                            <button type="button" class="btn btn-primary btn-sm btn-fix-single" data-id="${item.customer_id}">
                                <i class="ri-magic-line me-1"></i> 1-Click Fix
                            </button>
                        </td>
                    </tr>
                `;
            });
            auditTableBody.innerHTML = rows;
        })
        .catch(err => {
            auditLoadingState.style.display = 'none';
            auditContentState.style.display = 'block';
            auditSummaryContainer.innerHTML = `<div class="alert alert-danger mb-0">Failed to load audit data: ${err.message}</div>`;
        });
    }

    modalDueAudit.addEventListener('show.bs.modal', function () {
        loadAuditDiscrepancies();
    });

    btnRescanAudit.addEventListener('click', function () {
        loadAuditDiscrepancies();
    });

    // Single Customer Fix
    document.addEventListener('click', function(e) {
        const btn = e.target.closest('.btn-fix-single');
        if (btn) {
            const id = btn.getAttribute('data-id');
            btn.disabled = true;
            btn.innerHTML = `<span class="spinner-border spinner-border-sm me-1"></span> Fixing...`;

            fetch(`{{ url('customers-due-fix') }}/${id}`, {
                method: 'POST',
                headers: {
                    'X-CSRF-TOKEN': '{{ csrf_token() }}',
                    'Accept': 'application/json'
                }
            })
            .then(res => res.json())
            .then(res => {
                if (res.success) {
                    const actionCell = document.getElementById(`audit-action-${id}`);
                    if (actionCell) {
                        actionCell.innerHTML = `<span class="badge bg-success font-12"><i class="ri-check-line me-1"></i> Fixed</span>`;
                    }
                    const row = document.getElementById(`audit-row-${id}`);
                    if (row) {
                        row.classList.add('table-success');
                    }
                    Swal.fire({
                        icon: 'success',
                        title: 'Fixed Successfully',
                        text: res.message,
                        timer: 2000,
                        showConfirmButton: false
                    });
                } else {
                    btn.disabled = false;
                    btn.innerHTML = `<i class="ri-magic-line me-1"></i> 1-Click Fix`;
                    Swal.fire('Error', res.message || 'Failed to fix', 'error');
                }
            })
            .catch(err => {
                btn.disabled = false;
                btn.innerHTML = `<i class="ri-magic-line me-1"></i> 1-Click Fix`;
                Swal.fire('Error', err.message, 'error');
            });
        }
    });

    // Fix All Customers
    btnFixAllDueModal.addEventListener('click', function() {
        Swal.fire({
            title: 'Fix All Due Discrepancies?',
            text: 'This will automatically generate missing sale journals, recalculate ledger statements, and synchronize all customer dues in one go.',
            icon: 'question',
            showCancelButton: true,
            confirmButtonColor: '#0acf97',
            cancelButtonColor: '#6c757d',
            confirmButtonText: 'Yes, Fix All Now!'
        }).then((result) => {
            if (result.isConfirmed) {
                btnFixAllDueModal.disabled = true;
                btnFixAllDueModal.innerHTML = `<span class="spinner-border spinner-border-sm me-1"></span> Fixing All...`;

                fetch("{{ route('customers.due-fix') }}", {
                    method: 'POST',
                    headers: {
                        'X-CSRF-TOKEN': '{{ csrf_token() }}',
                        'Accept': 'application/json'
                    }
                })
                .then(res => res.json())
                .then(res => {
                    btnFixAllDueModal.disabled = false;
                    btnFixAllDueModal.innerHTML = `<i class="ri-magic-line me-1"></i> Fix All Discrepancies (1-Click)`;

                    if (res.success) {
                        Swal.fire({
                            icon: 'success',
                            title: 'All Fixed!',
                            text: res.message,
                            timer: 2500,
                            showConfirmButton: false
                        });
                        loadAuditDiscrepancies();
                    } else {
                        Swal.fire('Error', res.message || 'Failed to fix all', 'error');
                    }
                })
                .catch(err => {
                    btnFixAllDueModal.disabled = false;
                    btnFixAllDueModal.innerHTML = `<i class="ri-magic-line me-1"></i> Fix All Discrepancies (1-Click)`;
                    Swal.fire('Error', err.message, 'error');
                });
            }
        });
    });
});
</script>

