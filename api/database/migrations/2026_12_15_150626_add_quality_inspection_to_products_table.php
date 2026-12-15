<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('products', function (Blueprint $table) {
            $table->string('quality_status')->default('pending');
            $table->json('quality_check')->nullable();
            $table->text('quality_notes')->nullable();
            $table->foreignId('inspected_by')
                ->nullable()
                ->constrained('users')
                ->nullOnDelete();
            $table->timestamp('inspected_at')->nullable();
        });
    }

    public function down(): void
    {
        Schema::table('products', function (Blueprint $table) {
            $table->dropConstrainedForeignId('inspected_by');
            $table->dropColumn([
                'quality_status',
                'quality_check',
                'quality_notes',
                'inspected_at',
            ]);
        });
    }
};
