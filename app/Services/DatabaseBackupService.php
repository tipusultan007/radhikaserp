<?php

namespace App\Services;

use Illuminate\Support\Facades\DB;
use Carbon\Carbon;
use Exception;

class DatabaseBackupService
{
    protected string $backupDir;

    public function __construct()
    {
        $this->backupDir = storage_path('app/backups');
        if (!file_exists($this->backupDir)) {
            mkdir($this->backupDir, 0755, true);
        }
    }

    /**
     * Get directory path for backups.
     */
    public function getBackupDir(): string
    {
        return $this->backupDir;
    }

    /**
     * Get list of all backup files, newest first.
     */
    public function getBackups(): array
    {
        if (!file_exists($this->backupDir)) {
            return [];
        }

        $files = scandir($this->backupDir);
        $backups = [];

        foreach ($files as $file) {
            if ($file === '.' || $file === '..' || $file === '.gitignore') {
                continue;
            }

            $fullPath = $this->backupDir . DIRECTORY_SEPARATOR . $file;
            if (!is_file($fullPath)) {
                continue;
            }

            $ext = strtolower(pathinfo($file, PATHINFO_EXTENSION));
            if (!in_array($ext, ['sql', 'gz'])) {
                continue;
            }

            $size = filesize($fullPath);
            $mtime = filemtime($fullPath);

            $backups[] = [
                'filename' => $file,
                'path' => $fullPath,
                'size' => $size,
                'formatted_size' => $this->formatBytes($size),
                'created_at' => Carbon::createFromTimestamp($mtime),
                'is_compressed' => str_ends_with($file, '.gz'),
            ];
        }

        // Sort newest first
        usort($backups, function ($a, $b) {
            return $b['created_at']->timestamp <=> $a['created_at']->timestamp;
        });

        return $backups;
    }

    /**
     * Create a full database backup.
     *
     * @param string|null $customName
     * @param bool $compress
     * @return array
     * @throws Exception
     */
    public function createBackup(?string $customName = null, bool $compress = true): array
    {
        // Increase time and memory limits for backup execution
        set_time_limit(300);
        ini_set('memory_limit', '512M');

        $startTime = microtime(true);
        $dbName = config('database.connections.mysql.database');
        $pdo = DB::connection()->getPdo();

        $prefix = $customName ? preg_replace('/[^a-zA-Z0-9_\-]/', '_', trim($customName)) : 'db_backup';
        $timestamp = date('Y-m-d_H-i-s');
        $baseFilename = "{$prefix}_{$timestamp}.sql";
        $sqlPath = $this->backupDir . DIRECTORY_SEPARATOR . $baseFilename;

        $handle = fopen($sqlPath, 'w+');
        if (!$handle) {
            throw new Exception("Unable to create backup file at: {$sqlPath}");
        }

        // Write SQL Header
        fwrite($handle, "-- ====================================================\n");
        fwrite($handle, "-- Radhikas ERP Database Backup\n");
        fwrite($handle, "-- Generated: " . date('Y-m-d H:i:s') . "\n");
        fwrite($handle, "-- Database: {$dbName}\n");
        fwrite($handle, "-- ====================================================\n\n");
        fwrite($handle, "SET FOREIGN_KEY_CHECKS=0;\n");
        fwrite($handle, "SET SQL_MODE=\"NO_AUTO_VALUE_ON_ZERO\";\n");
        fwrite($handle, "SET NAMES utf8mb4;\n\n");

        $tables = DB::select('SHOW FULL TABLES WHERE Table_type = "BASE TABLE"');
        $key = "Tables_in_" . $dbName;
        $totalTables = 0;
        $totalRows = 0;

        foreach ($tables as $t) {
            $table = $t->$key;
            $totalTables++;

            fwrite($handle, "\n-- ----------------------------------------------------\n");
            fwrite($handle, "-- Table structure for table `{$table}`\n");
            fwrite($handle, "-- ----------------------------------------------------\n");
            fwrite($handle, "DROP TABLE IF EXISTS `{$table}`;\n");

            $create = DB::select("SHOW CREATE TABLE `{$table}`");
            if (!empty($create)) {
                fwrite($handle, $create[0]->{'Create Table'} . ";\n\n");
            }

            $count = DB::table($table)->count();
            if ($count > 0) {
                $totalRows += $count;
                fwrite($handle, "-- Dumping data for table `{$table}` ({$count} rows)\n");
                $cols = null;

                DB::table($table)->orderBy(DB::raw('1'))->chunk(300, function ($rows) use ($handle, $pdo, $table, &$cols) {
                    if ($rows->isEmpty()) {
                        return;
                    }

                    if (!$cols) {
                        $first = (array) $rows->first();
                        $colNames = array_map(function ($c) {
                            return "`{$c}`";
                        }, array_keys($first));
                        $cols = implode(', ', $colNames);
                    }

                    $valuesArr = [];
                    foreach ($rows as $row) {
                        $vals = [];
                        foreach ((array) $row as $val) {
                            if (is_null($val)) {
                                $vals[] = 'NULL';
                            } elseif (is_numeric($val) && !is_string($val)) {
                                $vals[] = $val;
                            } else {
                                $vals[] = $pdo->quote($val);
                            }
                        }
                        $valuesArr[] = "(" . implode(', ', $vals) . ")";
                    }
                    fwrite($handle, "INSERT INTO `{$table}` ({$cols}) VALUES\n" . implode(",\n", $valuesArr) . ";\n");
                });
                fwrite($handle, "\n");
            }
        }

        fwrite($handle, "SET FOREIGN_KEY_CHECKS=1;\n");
        fclose($handle);

        $finalPath = $sqlPath;
        $finalFilename = $baseFilename;

        // Compress if requested
        if ($compress && function_exists('gzopen')) {
            $gzPath = $sqlPath . '.gz';
            $gz = gzopen($gzPath, 'w9');
            $fp = fopen($sqlPath, 'rb');

            while (!feof($fp)) {
                gzwrite($gz, fread($fp, 1024 * 512));
            }

            fclose($fp);
            gzclose($gz);

            // Remove original uncompressed .sql file to save disk space
            unlink($sqlPath);

            $finalPath = $gzPath;
            $finalFilename = $baseFilename . '.gz';
        }

        $duration = round(microtime(true) - $startTime, 2);
        $fileSize = filesize($finalPath);

        return [
            'success' => true,
            'filename' => $finalFilename,
            'path' => $finalPath,
            'size' => $fileSize,
            'formatted_size' => $this->formatBytes($fileSize),
            'tables_count' => $totalTables,
            'rows_count' => $totalRows,
            'duration' => $duration,
            'is_compressed' => str_ends_with($finalFilename, '.gz'),
            'message' => "Backup '{$finalFilename}' created successfully in {$duration}s ({$this->formatBytes($fileSize)}).",
        ];
    }

    /**
     * Restore database from a backup file (.sql or .sql.gz).
     *
     * @param string $filenameOrPath
     * @return array
     * @throws Exception
     */
    public function restoreBackup(string $filenameOrPath): array
    {
        set_time_limit(600);
        ini_set('memory_limit', '512M');

        $filePath = str_contains($filenameOrPath, DIRECTORY_SEPARATOR) || str_contains($filenameOrPath, '/')
            ? $filenameOrPath
            : $this->backupDir . DIRECTORY_SEPARATOR . basename($filenameOrPath);

        if (!file_exists($filePath) || !is_file($filePath)) {
            throw new Exception("Backup file not found: " . basename($filePath));
        }

        // Only restore files that live inside the backup directory.
        $realFile = realpath($filePath);
        $realDir = realpath($this->backupDir);
        if ($realFile === false || $realDir === false
            || !str_starts_with($realFile, $realDir . DIRECTORY_SEPARATOR)) {
            throw new Exception("Restore is only allowed from files in the backup directory.");
        }

        $lower = strtolower($realFile);
        if (!str_ends_with($lower, '.sql') && !str_ends_with($lower, '.gz')) {
            throw new Exception("Invalid backup file type. Only .sql and .sql.gz files can be restored.");
        }
        $filePath = $realFile;

        $startTime = microtime(true);
        $pdo = DB::connection()->getPdo();
        $pdo->setAttribute(\PDO::ATTR_ERRMODE, \PDO::ERRMODE_EXCEPTION);

        $isGz = str_ends_with(strtolower($filePath), '.gz');

        $pdo->exec("SET FOREIGN_KEY_CHECKS=0");
        $pdo->exec("SET SQL_MODE=\"NO_AUTO_VALUE_ON_ZERO\"");

        if ($isGz) {
            $handle = gzopen($filePath, 'rb');
            $readFn = function () use ($handle) {
                return gzgets($handle);
            };
            $closeFn = function () use ($handle) {
                gzclose($handle);
            };
        } else {
            $handle = fopen($filePath, 'r');
            $readFn = function () use ($handle) {
                return fgets($handle);
            };
            $closeFn = function () use ($handle) {
                fclose($handle);
            };
        }

        $query = '';
        $statementCount = 0;

        try {
            while (($line = $readFn()) !== false) {
                $trimmed = trim($line);
                if ($trimmed === '' || str_starts_with($trimmed, '--') || str_starts_with($trimmed, '/*') || str_starts_with($trimmed, '#')) {
                    continue;
                }

                $query .= $line;

                if (str_ends_with($trimmed, ';')) {
                    $pdo->exec($query);
                    $query = '';
                    $statementCount++;
                }
            }

            // Execute any remaining query
            if (trim($query) !== '') {
                $pdo->exec($query);
                $statementCount++;
            }
        } finally {
            $closeFn();
            $pdo->exec("SET FOREIGN_KEY_CHECKS=1");
        }

        $duration = round(microtime(true) - $startTime, 2);
        $filename = basename($filePath);

        return [
            'success' => true,
            'filename' => $filename,
            'statements_count' => $statementCount,
            'duration' => $duration,
            'message' => "Database successfully restored from '{$filename}' in {$duration}s ({$statementCount} statements executed).",
        ];
    }

    /**
     * Delete a backup file.
     *
     * @param string $filename
     * @return bool
     */
    public function deleteBackup(string $filename): bool
    {
        $safeName = basename($filename);
        $filePath = $this->backupDir . DIRECTORY_SEPARATOR . $safeName;

        if (file_exists($filePath) && is_file($filePath)) {
            return unlink($filePath);
        }

        return false;
    }

    /**
     * Get path for download.
     *
     * @param string $filename
     * @return string|null
     */
    public function getBackupPath(string $filename): ?string
    {
        $safeName = basename($filename);
        $filePath = $this->backupDir . DIRECTORY_SEPARATOR . $safeName;

        if (file_exists($filePath) && is_file($filePath)) {
            return $filePath;
        }

        return null;
    }

    /**
     * Format bytes to human readable format.
     */
    protected function formatBytes(int $bytes, int $precision = 2): string
    {
        $units = ['B', 'KB', 'MB', 'GB', 'TB'];
        $bytes = max($bytes, 0);
        $pow = floor(($bytes ? log($bytes) : 0) / log(1024));
        $pow = min($pow, count($units) - 1);
        $bytes /= pow(1024, $pow);

        return round($bytes, $precision) . ' ' . $units[$pow];
    }
}

