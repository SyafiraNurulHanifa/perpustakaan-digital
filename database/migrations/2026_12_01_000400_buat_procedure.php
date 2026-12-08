<?php

use App\Support\SqlFile;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        SqlFile::run(database_path('sql/05_procedure.sql'));
    }

    public function down(): void
    {
        $procs = DB::select(
            "SELECT ROUTINE_NAME AS nama FROM information_schema.ROUTINES
             WHERE ROUTINE_SCHEMA = DATABASE() AND ROUTINE_TYPE = 'PROCEDURE'
               AND ROUTINE_NAME LIKE 'sp\\_%' AND ROUTINE_NAME <> 'sp_catat_log'"
        );
        foreach ($procs as $p) {
            DB::unprepared("DROP PROCEDURE IF EXISTS `{$p->nama}`");
        }
    }
};
