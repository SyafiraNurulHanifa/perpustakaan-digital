<?php

use App\Support\SqlFile;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        SqlFile::run(database_path('sql/04_trigger.sql'));
    }

    public function down(): void
    {
        $triggers = DB::select(
            "SELECT TRIGGER_NAME AS nama FROM information_schema.TRIGGERS
             WHERE TRIGGER_SCHEMA = DATABASE() AND TRIGGER_NAME LIKE 'trg\\_%'"
        );
        foreach ($triggers as $t) {
            DB::unprepared("DROP TRIGGER IF EXISTS `{$t->nama}`");
        }
    }
};
