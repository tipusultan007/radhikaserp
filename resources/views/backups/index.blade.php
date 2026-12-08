@extends('layouts.vertical', ['page_title' => 'Database Backup & Restore', 'mode' => $mode ?? '', 'demo' => $demo ?? ''])

@section('content')
<div class="container-fluid">
    {{-- Page Header --}}
    <div class="row">
        <div class="col-12">
            <div class="page-title-box justify-content-between d-flex align-items-md-center flex-md-row flex-column">
                <h4 class="page-title"><i class="ri-database-2-line me-1 text-primary"></i> Database Backup & Restore</h4>
                <ol class="breadcrumb m-0">
                    <li class="breadcrumb-item"><a href="{{ route('home') }}">ERP</a></li>
                    <li class="breadcrumb-item"><a href="{{ route('settings.index') }}">Settings</a></li>
                    <li class="breadcrumb-item active">Database Backup</li>
                </ol>
            </div>
        </div>
    </div>

    {{-- Session Notifications --}}
    @if (session('success'))
        <div class="alert alert-success alert-dismissible fade show" role="alert">
            <i class="ri-checkbox-circle-line me-1"></i> {{ session('success') }}
            <button type="button" class="btn-close" data-bs-dismiss="alert" aria-label="Close"></button>
        </div>
    @endif

    @if (isset($errors) && $errors->any())
        <div class="alert alert-danger alert-dismissible fade show" role="alert">
            <i class="ri-error-warning-line me-1"></i> {{ $errors->first() }}
            <button type="button" class="btn-close" data-bs-dismiss="alert" aria-label="Close"></button>
        </div>
    @endif

    {{-- System Status Overview Cards --}}
    <div class="row">
        <div class="col-md-3 col-sm-6 mb-3">
            <div class="card border-0 shadow-sm h-100">
                <div class="card-body d-flex align-items-center">
                    <div class="avatar-sm bg-primary-subtle text-primary rounded-circle d-flex align-items-center justify-content-center me-3" style="width: 48px; height: 48px;">
                        <i class="ri-database-line fs-3"></i>
                    </div>
                    <div>
                        <span class="text-muted text-uppercase font-11 fw-bold">Active Database</span>
                        <h4 class="m-0 fw-bold text-dark">{{ $dbName }}</h4>
                        <small class="text-success fw-semibold"><i class="ri-check-line"></i> {{ $tableCount }} Tables ({{ number_format($totalRows) }} rows)</small>
                    </div>
                </div>
            </div>
        </div>

        <div class="col-md-3 col-sm-6 mb-3">
            <div class="card border-0 shadow-sm h-100">
                <div class="card-body d-flex align-items-center">
                    <div class="avatar-sm bg-info-subtle text-info rounded-circle d-flex align-items-center justify-content-center me-3" style="width: 48px; height: 48px;">
                        <i class="ri-archive-line fs-3"></i>
                    </div>
                    <div>
                        <span class="text-muted text-uppercase font-11 fw-bold">Total Backups</span>
                        <h4 class="m-0 fw-bold text-dark">{{ count($backups) }}</h4>
                        <small class="text-muted">Snapshots available</small>
                    </div>
                </div>
            </div>
        </div>

        <div class="col-md-3 col-sm-6 mb-3">
            <div class="card border-0 shadow-sm h-100">
                <div class="card-body d-flex align-items-center">
                    <div class="avatar-sm bg-warning-subtle text-warning rounded-circle d-flex align-items-center justify-content-center me-3" style="width: 48px; height: 48px;">
                        <i class="ri-hard-drive-2-line fs-3"></i>
                    </div>
                    <div>
                        <span class="text-muted text-uppercase font-11 fw-bold">Storage Used</span>
                        <h4 class="m-0 fw-bold text-dark">{{ round($totalBackupBytes / 1024 / 1024, 2) }} MB</h4>
                        <small class="text-muted">In storage/app/backups</small>
                    </div>
                </div>
            </div>
        </div>

        <div class="col-md-3 col-sm-6 mb-3">
            <div class="card border-0 shadow-sm h-100">
                <div class="card-body d-flex align-items-center">
                    <div class="avatar-sm bg-success-subtle text-success rounded-circle d-flex align-items-center justify-content-center me-3" style="width: 48px; height: 48px;">
                        <i class="ri-time-line fs-3"></i>
                    </div>
                    <div>
                        <span class="text-muted text-uppercase font-11 fw-bold">Last Backup</span>
                        <h5 class="m-0 fw-bold text-dark">
                            @if(!empty($backups))
                                {{ $backups[0]['created_at']->diffForHumans() }}
                            @else
                                Never
                            @endif
                        </h5>
                        <small class="text-muted">
                            @if(!empty($backups))
                                {{ $backups[0]['created_at']->format('d M Y, h:i A') }}
                            @else
                                No backups yet
                            @endif
                        </small>
                    </div>
                </div>
            </div>
        </div>
    </div>

    {{-- Main Backups Card --}}
    <div class="row">
        <div class="col-12">
            <div class="card border-0 shadow-sm">
                <div class="card-body">
                    {{-- Action Toolbar --}}
                    <div class="d-flex flex-wrap justify-content-between align-items-center mb-3 gap-2">
                        <div>
                            <h4 class="header-title m-0">Database Snapshots</h4>
                            <p class="text-muted font-13 mb-0">Create on-demand full database backups before major operations or restore any previous snapshot.</p>
                        </div>
                        <div class="d-flex gap-2">
                            <button type="button" class="btn btn-outline-danger" data-bs-toggle="modal" data-bs-target="#uploadRestoreModal">
                                <i class="ri-upload-cloud-2-line me-1"></i> Upload &amp; Restore
                            </button>
                            <button type="button" class="btn btn-primary" data-bs-toggle="modal" data-bs-target="#createBackupModal">
                                <i class="ri-add-circle-line me-1"></i> Create Backup Now
                            </button>
                        </div>
                    </div>

                    {{-- Info Alert --}}
                    <div class="alert alert-info border border-info-subtle shadow-none mb-3 d-flex align-items-center">
                        <i class="ri-information-line fs-3 me-2"></i>
                        <div>
                            <strong>Safety Tip:</strong> Before performing database fixes, bulk operations, or due balance recalculations, click <strong>"Create Backup Now"</strong>. If anything unintended happens, you can click <strong>"Restore"</strong> to immediately roll the entire database back to that point.
                        </div>
                    </div>

                    {{-- Backups Table --}}
                    @if(empty($backups))
                        <div class="text-center py-5">
                            <div class="avatar-lg bg-light text-muted rounded-circle d-flex align-items-center justify-content-center mx-auto mb-3" style="width: 80px; height: 80px;">
                                <i class="ri-archive-line fs-1"></i>
                            </div>
                            <h4 class="text-dark fw-bold">No Database Backups Found</h4>
                            <p class="text-muted mb-3">You haven't created any database backups yet. Create your first snapshot now.</p>
                            <button type="button" class="btn btn-primary" data-bs-toggle="modal" data-bs-target="#createBackupModal">
                                <i class="ri-add-circle-line me-1"></i> Create First Backup
                            </button>
                        </div>
                    @else
                        <div class="table-responsive">
                            <table class="table table-bordered table-hover align-middle mb-0 font-14">
                                <thead class="table-light">
                                    <tr>
                                        <th>#</th>
                                        <th>Backup Filename</th>
                                        <th>Format</th>
                                        <th>Created At</th>
                                        <th>File Size</th>
                                        <th class="text-end" style="min-width: 200px;">Actions</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    @foreach($backups as $index => $b)
                                        <tr>
                                            <td class="text-muted">{{ $index + 1 }}</td>
                                            <td>
                                                <div class="d-flex align-items-center">
                                                    @if($b['is_compressed'])
                                                        <i class="ri-file-zip-line text-warning fs-3 me-2"></i>
                                                    @else
                                                        <i class="ri-file-code-line text-primary fs-3 me-2"></i>
                                                    @endif
                                                    <div>
                                                        <span class="fw-bold text-dark">{{ $b['filename'] }}</span>
                                                        <small class="d-block text-muted font-11">{{ $b['path'] }}</small>
                                                    </div>
                                                </div>
                                            </td>
                                            <td>
                                                @if($b['is_compressed'])
                                                    <span class="badge bg-warning-subtle text-warning border border-warning-subtle">
                                                        <i class="ri-archive-line me-1"></i> GZ Compressed
                                                    </span>
                                                @else
                                                    <span class="badge bg-primary-subtle text-primary border border-primary-subtle">
                                                        <i class="ri-file-text-line me-1"></i> Plain SQL
                                                    </span>
                                                @endif
                                            </td>
                                            <td>
                                                <span class="fw-semibold text-dark">{{ $b['created_at']->format('d M, Y - h:i:s A') }}</span>
                                                <small class="d-block text-muted font-11">{{ $b['created_at']->diffForHumans() }}</small>
                                            </td>
                                            <td>
                                                <span class="badge bg-light text-dark border font-12">{{ $b['formatted_size'] }}</span>
                                            </td>
                                            <td class="text-end">
                                                <div class="btn-group btn-group-sm">
                                                    {{-- Download --}}
                                                    <a href="{{ route('backups.download', $b['filename']) }}" class="btn btn-outline-success" title="Download to your computer">
                                                        <i class="ri-download-2-line me-1"></i> Download
                                                    </a>

                                                    {{-- Restore --}}
                                                    <button type="button" class="btn btn-outline-danger btn-restore-backup" data-filename="{{ $b['filename'] }}" title="Restore database from this snapshot">
                                                        <i class="ri-history-line me-1"></i> Restore
                                                    </button>

                                                    {{-- Delete --}}
                                                    <form action="{{ route('backups.destroy', $b['filename']) }}" method="POST" class="d-inline form-delete-backup">
                                                        @csrf
                                                        @method('DELETE')
                                                        <button type="button" class="btn btn-outline-secondary btn-delete-backup" data-filename="{{ $b['filename'] }}" title="Delete this backup file">
                                                            <i class="ri-delete-bin-line"></i>
                                                        </button>
                                                    </form>
                                                </div>
                                            </td>
                                        </tr>
                                    @endforeach
                                </tbody>
                            </table>
                        </div>
                    @endif
                </div>
            </div>
        </div>
    </div>
</div>

{{-- Modal: Create Backup --}}
<div class="modal fade" id="createBackupModal" tabindex="-1" aria-labelledby="createBackupModalLabel" aria-hidden="true" data-bs-backdrop="static">
    <div class="modal-dialog">
        <div class="modal-content border-0 shadow-lg">
            <form action="{{ route('backups.create') }}" method="POST" id="formCreateBackup">
                @csrf
                <div class="modal-header bg-primary text-white py-2 px-3">
                    <h5 class="modal-title d-flex align-items-center" id="createBackupModalLabel">
                        <i class="ri-database-2-line me-2"></i> Create Database Backup
                    </h5>
                    <button type="button" class="btn-close btn-close-white" data-bs-dismiss="modal" aria-label="Close"></button>
                </div>
                <div class="modal-body p-3">
                    <div class="mb-3">
                        <label for="custom_name" class="form-label fw-bold">Backup Label / Note (Optional)</label>
                        <input type="text" class="form-control" id="custom_name" name="custom_name" placeholder="e.g. before_due_sync, release_v1">
                        <small class="text-muted">A short tag included in the filename to help you identify the snapshot.</small>
                    </div>

                    <div class="form-check form-switch mb-3">
                        <input class="form-check-input" type="checkbox" id="compress" name="compress" value="1" checked>
                        <label class="form-check-label fw-bold" for="compress">
                            Compress with Gzip (.sql.gz) <span class="badge bg-success-subtle text-success ms-1">Recommended</span>
                        </label>
                        <small class="d-block text-muted">Reduces backup size by up to 95% (takes ~0.6MB instead of 10MB) while maintaining 100% data fidelity.</small>
                    </div>

                    <div class="alert alert-light border font-12 mb-0">
                        <i class="ri-shield-check-line text-success me-1"></i>
                        The backup includes all tables, schema definitions, constraints, sequences, and data rows.
                    </div>
                </div>
                <div class="modal-footer py-2 bg-light">
                    <button type="button" class="btn btn-light btn-sm" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-primary btn-sm" id="btnSubmitCreateBackup">
                        <i class="ri-save-line me-1"></i> Start Backup
                    </button>
                </div>
            </form>
        </div>
    </div>
</div>

{{-- Modal: Upload & Restore --}}
<div class="modal fade" id="uploadRestoreModal" tabindex="-1" aria-labelledby="uploadRestoreModalLabel" aria-hidden="true" data-bs-backdrop="static">
    <div class="modal-dialog">
        <div class="modal-content border-0 shadow-lg">
            <form action="{{ route('backups.restore') }}" method="POST" enctype="multipart/form-data" id="formUploadRestore">
                @csrf
                <div class="modal-header bg-danger text-white py-2 px-3">
                    <h5 class="modal-title d-flex align-items-center" id="uploadRestoreModalLabel">
                        <i class="ri-upload-cloud-2-line me-2"></i> Upload &amp; Restore Database
                    </h5>
                    <button type="button" class="btn-close btn-close-white" data-bs-dismiss="modal" aria-label="Close"></button>
                </div>
                <div class="modal-body p-3">
                    <div class="alert alert-danger border border-danger-subtle d-flex align-items-start mb-3">
                        <i class="ri-alert-line fs-3 me-2 mt-1"></i>
                        <div>
                            <strong>CRITICAL WARNING:</strong> Restoring a backup will overwrite the current database tables with data from the uploaded file. Any records created after this backup will be replaced.
                        </div>
                    </div>

                    <div class="mb-3">
                        <label for="backup_file" class="form-label fw-bold">Select Backup File (.sql or .sql.gz) *</label>
                        <input type="file" class="form-control" id="backup_file" name="backup_file" accept=".sql,.gz" required>
                        <small class="text-muted">Maximum file size: 200MB. Both uncompressed .sql and compressed .sql.gz are supported.</small>
                    </div>

                    <div class="mb-3">
                        <label for="restore_password" class="form-label fw-bold">Your Password *</label>
                        <input type="password" class="form-control" id="restore_password" name="password" autocomplete="current-password" required>
                        <small class="text-muted">Required to confirm the restore. A safety backup of the current data is taken automatically first.</small>
                    </div>
                </div>
                <div class="modal-footer py-2 bg-light">
                    <button type="button" class="btn btn-light btn-sm" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-danger btn-sm" id="btnSubmitUploadRestore">
                        <i class="ri-history-line me-1"></i> Upload &amp; Restore Database
                    </button>
                </div>
            </form>
        </div>
    </div>
</div>

{{-- Hidden Form for Restoring Existing Backups --}}
<form id="formRestoreExisting" action="{{ route('backups.restore') }}" method="POST" style="display: none;">
    @csrf
    <input type="hidden" name="filename" id="restore_filename_input">
    <input type="hidden" name="password" id="restore_password_input">
</form>
@endsection

@section('script')
<script src="https://cdn.jsdelivr.net/npm/sweetalert2@11"></script>
<script>
document.addEventListener('DOMContentLoaded', function () {
    // 1. Loading indicator on Create Backup submit
    const formCreateBackup = document.getElementById('formCreateBackup');
    const btnSubmitCreateBackup = document.getElementById('btnSubmitCreateBackup');
    if (formCreateBackup && btnSubmitCreateBackup) {
        formCreateBackup.addEventListener('submit', function () {
            btnSubmitCreateBackup.disabled = true;
            btnSubmitCreateBackup.innerHTML = `<span class="spinner-border spinner-border-sm me-1"></span> Backing up database...`;
        });
    }

    // 2. Loading indicator on Upload & Restore submit
    const formUploadRestore = document.getElementById('formUploadRestore');
    const btnSubmitUploadRestore = document.getElementById('btnSubmitUploadRestore');
    if (formUploadRestore && btnSubmitUploadRestore) {
        formUploadRestore.addEventListener('submit', function (e) {
            e.preventDefault();
            Swal.fire({
                title: 'Confirm Database Overwrite?',
                text: 'Restoring from this file will overwrite existing data. Are you sure you want to proceed?',
                icon: 'warning',
                showCancelButton: true,
                confirmButtonColor: '#d33',
                cancelButtonColor: '#6c757d',
                confirmButtonText: 'Yes, Overwrite & Restore!'
            }).then((result) => {
                if (result.isConfirmed) {
                    btnSubmitUploadRestore.disabled = true;
                    btnSubmitUploadRestore.innerHTML = `<span class="spinner-border spinner-border-sm me-1"></span> Restoring database (this may take a few seconds)...`;
                    formUploadRestore.submit();
                }
            });
        });
    }

    // 3. Restore existing backup trigger with SweetAlert2
    document.querySelectorAll('.btn-restore-backup').forEach(button => {
        button.addEventListener('click', function () {
            const filename = this.getAttribute('data-filename');
            Swal.fire({
                title: 'Restore Database?',
                html: `Are you sure you want to restore database from snapshot: <br><strong>${filename}</strong>?<br><br><span class="text-danger fw-bold">Warning: Current database state will be rolled back to this snapshot!</span><br><small class="text-muted">A safety backup of the current data is taken automatically first. Enter your password to confirm.</small>`,
                icon: 'warning',
                input: 'password',
                inputPlaceholder: 'Your password',
                inputAttributes: { autocomplete: 'current-password' },
                inputValidator: (value) => !value ? 'Password is required to restore.' : null,
                showCancelButton: true,
                confirmButtonColor: '#d33',
                cancelButtonColor: '#6c757d',
                confirmButtonText: 'Yes, Restore Snapshot!'
            }).then((result) => {
                if (result.isConfirmed) {
                    document.getElementById('restore_password_input').value = result.value;
                    // Show full-page loader
                    Swal.fire({
                        title: 'Restoring Database...',
                        html: 'Please wait while the database is being restored. Do not close or refresh this page.',
                        allowOutsideClick: false,
                        allowEscapeKey: false,
                        didOpen: () => {
                            Swal.showLoading();
                        }
                    });

                    document.getElementById('restore_filename_input').value = filename;
                    document.getElementById('formRestoreExisting').submit();
                }
            });
        });
    });

    // 4. Delete backup confirmation
    document.querySelectorAll('.btn-delete-backup').forEach(button => {
        button.addEventListener('click', function () {
            const filename = this.getAttribute('data-filename');
            const form = this.closest('form');

            Swal.fire({
                title: 'Delete Backup?',
                text: `Are you sure you want to permanently delete '${filename}'?`,
                icon: 'question',
                showCancelButton: true,
                confirmButtonColor: '#d33',
                cancelButtonColor: '#6c757d',
                confirmButtonText: 'Yes, Delete File'
            }).then((result) => {
                if (result.isConfirmed) {
                    form.submit();
                }
            });
        });
    });
});
</script>
@endsection
