<?php

namespace App\Http\Controllers;

use App\Models\Payment;
use App\Models\Product;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class AdminController extends Controller
{
    private function onlyAdmin(Request $request): void
    {
        abort_unless($request->user()->role === 'admin', 403, 'Hanya admin');
    }

    // Produk baru yang menunggu pemeriksaan pertama
    public function products(Request $request)
    {
        $this->onlyAdmin($request);

        return Product::with('images', 'seller:id,name')
            ->where('status', 'pending')
            ->where('quality_status', 'pending')
            ->whereNull('inspected_at')
            ->latest()
            ->get();
    }

    // Produk yang dikirim ulang setelah diperbaiki penjual
    public function revisedProducts(Request $request)
    {
        $this->onlyAdmin($request);

        return Product::with('images', 'seller:id,name')
            ->where('status', 'pending')
            ->where('quality_status', 'pending')
            ->whereNotNull('inspected_at')
            ->latest()
            ->get();
    }

    // Riwayat pemeriksaan produk
    public function inspectionHistory(Request $request)
    {
        $this->onlyAdmin($request);

        return Product::with('images', 'seller:id,name')
            ->whereIn('quality_status', [
                'approved',
                'revision',
                'rejected',
            ])
            ->latest('inspected_at')
            ->get();
    }


    // Menyimpan hasil pemeriksaan kualitas produk
    public function inspect(Request $request, Product $product)
    {
        $this->onlyAdmin($request);

        abort_unless($product->status === 'pending', 422, 'Produk sudah diproses');

        $validated = $request->validate([
            'quality_check' => 'required|array',
            'quality_check.*' => 'required|boolean',
            'quality_notes' => 'nullable|string|max:2000',
            'decision' => 'required|in:approved,revision,rejected',
        ]);

        $decision = $validated['decision'];

        $product->update([
            'quality_status' => $decision,
            'quality_check' => $validated['quality_check'],
            'quality_notes' => $validated['quality_notes'] ?? null,
            'inspected_by' => $request->user()->id,
            'inspected_at' => now(),
            'status' => match ($decision) {
                'approved' => 'published',
                'revision' => 'pending',
                'rejected' => 'rejected',
            },
        ]);

        return response()->json([
            'message' => 'Hasil pemeriksaan berhasil disimpan.',
            'product' => $product->fresh(),
        ]);
    }


    // Pembayaran yang perlu dicek (default: pending)
    public function payments(Request $request)
    {
        $this->onlyAdmin($request);

        return Payment::with('order.product', 'order.buyer:id,name')
            ->where('status', $request->get('status', 'pending'))
            ->latest()
            ->get();
    }

    // Admin sudah melihat uang masuk: pesanan diproses, barang jadi terjual
    public function confirm(Request $request, Payment $payment)
    {
        $this->onlyAdmin($request);
        abort_unless($payment->status === 'pending', 422, 'Pembayaran sudah diproses');
        
        abort_if(
            empty($payment->proof_path),
            422,
            'Pembeli belum mengunggah bukti pembayaran.'
        );
        
        DB::transaction(function () use ($request, $payment) {
            $payment->update([
                'status' => 'confirmed',
                'confirmed_by' => $request->user()->id,
                'confirmed_at' => now(),
            ]);
            $payment->order->update(['status' => 'diproses']);
            $payment->order->product->update(['status' => 'sold']);
        });

        return $payment->fresh('order');
    }

    
    // Pembayaran tidak valid: pembeli dapat mengunggah ulang bukti
    public function reject(Request $request, Payment $payment)
    {
        $this->onlyAdmin($request);
        abort_unless($payment->status === 'pending', 422, 'Pembayaran sudah diproses');

        $payment->update([
            'status' => 'rejected',
            'confirmed_by' => $request->user()->id,
            'confirmed_at' => now(),
        ]);

        return $payment->fresh('order');
    }

}