<?php

namespace App\Support;

use Illuminate\Support\Facades\DB;
use RuntimeException;

/**
 * Menjalankan file .sql di database/sql dari dalam migration Laravel.
 *
 * File yang sama juga bisa dijalankan manual lewat mysql CLI / phpMyAdmin,
 * karena memakai sintaks DELIMITER biasa. Kelas ini memecah file menjadi
 * pernyataan tunggal (memahami baris "DELIMITER x" dan mengabaikan komentar),
 * lalu menjalankan masing-masing dengan DB::unprepared().
 */
class SqlFile
{
    /** Jalankan seluruh pernyataan dalam file. */
    public static function run(string $path): void
    {
        foreach (self::statements($path) as $sql) {
            if (preg_match('/^CREATE\s+(FUNCTION|PROCEDURE)\s+(\w+)/i', $sql, $c)) {
                DB::unprepared("DROP {$c[1]} IF EXISTS {$c[2]}");
            }
            DB::unprepared($sql);
        }
    }

    /**
     * Pecah file menjadi daftar pernyataan SQL.
     *
     * @return list<string>
     */
    public static function statements(string $path): array
    {
        if (! is_file($path)) {
            throw new RuntimeException("File SQL tidak ditemukan: {$path}");
        }

        $delimiter  = ';';
        $buffer     = '';
        $statements = [];

        foreach (preg_split('/\R/', file_get_contents($path)) as $line) {
            $trimmed = trim($line);

            if (preg_match('/^DELIMITER\s+(\S+)$/i', $trimmed, $m)) {
                $delimiter = $m[1];
                continue;
            }
            // Baris komentar penuh di luar blok pernyataan diabaikan
            if ($buffer === '' && ($trimmed === '' || str_starts_with($trimmed, '--'))) {
                continue;
            }

            $buffer .= $line . "\n";

            if (str_ends_with(rtrim($line), $delimiter)) {
                $sql = rtrim(rtrim($buffer), $delimiter);
                if (trim($sql) !== '') {
                    $statements[] = trim($sql);
                }
                $buffer = '';
            }
        }

        if (trim($buffer) !== '') {
            $statements[] = trim($buffer);
        }

        return $statements;
    }
}
