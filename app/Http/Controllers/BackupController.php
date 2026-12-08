<?php

namespace App\Http\Controllers;

use App\Services\DatabaseBackupService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Exception;

class BackupController extends Controller
{
    protected DatabaseBackupService $backupService;

    public function __construct(DatabaseBackupService $backupService)
    {
        $this->backupService = $backupService;
    }

    /**
     * Display a listing of database backups.
     */
    public function index()
    {
        $backups = $this->backupService->getBackups();

        // Calculate storage stats
        $totalBackupBytes = array_sum(array_column($backups, 'size'));
        $dbName = config('database.connections.mysql.database');
        
        $tableCount = 0;
        $totalRows = 0;
        try {
            $tables = DB::select('SHOW FULL TABLES WHERE Table_type = "BASE TABLE"');
            $tableCount = count($tables);
            $key = "Tables_in_" . $dbName;
            foreach ($tables as $t) {
                $tableName = $t->$key;
                $totalRows += DB::table($tableName)->count();
            }
        } catch (Exception $e) {}

        return view('backups.index', compact(
            'backups',
            'totalBackupBytes',
            'dbName',
            'tableCount',
            'totalRows'
        ));
    }

    /**
     * Create a new database backup.
     */
    public function create(Request $request)
    {
        $request->validate([
            'custom_name' => 'nullable|string|max:50',
            'compress' => 'nullable|boolean',
        ]);

        try {
            $customName = $request->input('custom_name');
            $compress = $request->boolean('compress', true);

            $result = $this->backupService->createBackup($customName, $compress);

            if ($request->ajax() || $request->wantsJson()) {
                return response()->json($result);
            }

            return redirect()->route('backups.index')->with('success', $result['message']);
        } catch (Exception $e) {
            if ($request->ajax() || $request->wantsJson()) {
                return response()->json([
                    'success' => false,
                    'message' => 'Failed to create backup: ' . $e->getMessage()
                ], 500);
            }

            return redirect()->back()->withErrors(['error' => 'Failed to create backup: ' . $e->getMessage()]);
        }
    }

    /**
     * Download a backup file.
     */
    public function download(string $filename)
    {
        $filePath = $this->backupService->getBackupPath($filename);

        if (!$filePath) {
            return redirect()->route('backups.index')->withErrors(['error' => 'Backup file not found.']);
        }

        return response()->download($filePath, basename($filePath));
    }

    /**
     * Restore database from an existing backup or uploaded file.
     */
    public function restore(Request $request)
    {
        $request->validate([
            'filename' => 'nullable|string',
            'backup_file' => 'nullable|file|max:204800', // Max 200MB
            'password' => 'required|string',
        ]);

        // Restoring overwrites the whole database: re-confirm the user's password.
        if (!Hash::check($request->input('password'), $request->user()->password)) {
            $msg = 'Restore cancelled: the password you entered is incorrect.';
            if ($request->ajax() || $request->wantsJson()) {
                return response()->json(['success' => false, 'message' => $msg], 422);
            }
            return redirect()->back()->withErrors(['error' => $msg]);
        }

        try {
            $tempUploadedPath = null;
            $safetyBackup = null;

            if ($request->hasFile('backup_file')) {
                $file = $request->file('backup_file');
                $ext = strtolower($file->getClientOriginalExtension());

                if (!in_array($ext, ['sql', 'gz'])) {
                    throw new Exception("Invalid file type. Please upload a .sql or .sql.gz file.");
                }

                $tempName = 'upload_restore_' . time() . '.' . $ext;
                $tempUploadedPath = storage_path('app/backups/' . $tempName);
                $file->move(storage_path('app/backups'), $tempName);
                $target = $tempUploadedPath;
            } elseif ($request->filled('filename')) {
                // Only a bare file name from the backup folder, never a path.
                $target = basename($request->input('filename'));
            } else {
                throw new Exception("Please specify an existing backup or upload a backup file.");
            }

            // Safety net: snapshot the current database before overwriting it.
            $safetyBackup = $this->backupService->createBackup('pre_restore');

            $result = $this->backupService->restoreBackup($target);

            $safetyName = $safetyBackup['filename'] ?? null;
            if ($safetyName) {
                $result['message'] .= " A safety backup of the previous data was saved as '{$safetyName}'.";
            }

            // Clean up temporary uploaded file after successful or failed restore
            if ($tempUploadedPath && file_exists($tempUploadedPath)) {
                @unlink($tempUploadedPath);
            }

            if ($request->ajax() || $request->wantsJson()) {
                return response()->json($result);
            }

            return redirect()->route('backups.index')->with('success', $result['message']);
        } catch (Exception $e) {
            if (isset($tempUploadedPath) && file_exists($tempUploadedPath)) {
                @unlink($tempUploadedPath);
            }

            if ($request->ajax() || $request->wantsJson()) {
                return response()->json([
                    'success' => false,
                    'message' => 'Restore failed: ' . $e->getMessage()
                ], 500);
            }

            return redirect()->back()->withErrors(['error' => 'Restore failed: ' . $e->getMessage()]);
        }
    }

    /**
     * Delete a backup file.
     */
    public function destroy(string $filename, Request $request)
    {
        $deleted = $this->backupService->deleteBackup($filename);

        if ($deleted) {
            $msg = "Backup '{$filename}' deleted successfully.";
            if ($request->ajax() || $request->wantsJson()) {
                return response()->json(['success' => true, 'message' => $msg]);
            }
            return redirect()->route('backups.index')->with('success', $msg);
        }

        $err = "Could not delete backup file '{$filename}'.";
        if ($request->ajax() || $request->wantsJson()) {
            return response()->json(['success' => false, 'message' => $err], 404);
        }
        return redirect()->back()->withErrors(['error' => $err]);
    }
}

