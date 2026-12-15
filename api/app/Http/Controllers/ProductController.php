<?php

namespace App\Http\Controllers;

use App\Models\Product;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class ProductController extends Controller
{
    // Publik: daftar produk yang sudah terbit (filter: category, q, sort)
    public function index(Request $request)
    {
        $query = Product::with('images', 'seller:id,name')->where('status', 'published');

        if ($request->filled('category')) {
            $query->where('category', $request->category);
        }

        if ($request->filled('q')) {
            $q = $request->q;
            $query->where(fn ($w) => $w->where('name', 'like', "%{$q}%")->orWhere('brand', 'like', "%{$q}%"));
        }

        if ($request->sort === 'price_asc') {
            $query->orderBy('price');
        } elseif ($request->sort === 'price_desc') {
            $query->orderByDesc('price');
        } else {
            $query->latest();
        }

        return $query->paginate(20);
    }

    // Publik: detail satu produk
    public function show(Product $product)
    {
        abort_unless($product->status === 'published', 404);

        return $product->load('images', 'seller:id,name');
    }

    // Penjual: daftar produk milik sendiri (semua status)
    public function mine(Request $request)
    {
        return $request->user()->products()->with('images')->latest()->get();
    }

    // Penjual: unggah produk baru, status awal "pending" (menunggu kurasi admin)
    public function store(Request $request)
    {
        $data = $request->validate([
            'name' => 'required|string|max:150',
            'brand' => 'required|string|max:80',
            'city' => 'required|string|max:80',
            'price' => 'required|integer|min:1000',
            'old_price' => 'nullable|integer',
            'size' => 'required|string|max:20',
            'cond' => 'required|numeric|in:8.5,9,9.5,10',
            'category' => 'required|exists:categories,name',
            'description' => 'nullable|string',
            'images' => 'nullable|array|max:5',
            'images.*' => 'image|max:4096',
        ], ['category.exists' => 'Kategori tidak ditemukan']);

        $fields = collect($data)->except('images')->all();
        $fields['old_price'] = $data['old_price'] ?? $data['price'] * 3;
        $fields['status'] = 'pending';

        $product = $request->user()->products()->create($fields);

        foreach ($request->file('images', []) as $image) {
            $product->images()->create(['path' => $image->store('products', 'public')]);
        }

        return response()->json($product->load('images'), 201);
    }


    // Penjual: memperbaiki produk yang diminta revisi admin
    public function revise(Request $request, Product $product)
    {
        // Pastikan produk milik penjual yang sedang login
        abort_unless(
            $product->seller_id === $request->user()->id,
            403,
            'Kamu tidak memiliki produk ini.'
        );

        // Produk hanya bisa diedit jika diminta revisi admin
        abort_unless(
            $product->quality_status === 'revision',
            422,
            'Produk tidak sedang dalam status revisi.'
        );

        $data = $request->validate([
            'name' => 'required|string|max:150',
            'brand' => 'required|string|max:80',
            'city' => 'required|string|max:80',
            'price' => 'required|integer|min:1000',
            'old_price' => 'nullable|integer',
            'size' => 'required|string|max:20',
            'cond' => 'required|numeric|in:8.5,9,9.5,10',
            'category' => 'required|exists:categories,name',
            'description' => 'nullable|string',

            'remove_image_ids' => 'nullable|array',
            'remove_image_ids.*' => 'integer',
            'images' => 'nullable|array',
            'images.*' => 'image|max:4096',
        ]);

        // Ambil foto yang dipilih untuk dihapus
        $removeIds = $data['remove_image_ids'] ?? [];

        $removeImages = $product->images()
            ->whereIn('id', $removeIds)
            ->get();

        // Hitung jumlah foto setelah penghapusan dan penambahan
        $remainingCount = $product->images()->count()
            - $removeImages->count();

        $newImages = $request->file('images', []);

        if ($remainingCount + count($newImages) > 5) {
            return response()->json([
                'message' => 'Maksimal 5 foto produk.'
            ], 422);
        }

        // Hapus foto lama yang dipilih penjual
        foreach ($removeImages as $image) {
            Storage::disk('public')->delete($image->path);
            $image->delete();
        }

        // Simpan perubahan data produk
        $product->update([
            'name' => $data['name'],
            'brand' => $data['brand'],
            'city' => $data['city'],
            'price' => $data['price'],
            'old_price' => $data['old_price'] ?? null,
            'size' => $data['size'],
            'cond' => $data['cond'],
            'category' => $data['category'],
            'description' => $data['description'] ?? null,
            'quality_status' => 'pending',
            'quality_check' => null,
            'quality_notes' => null,
            'status' => 'pending',
        ]);

        // Simpan foto baru
        foreach ($newImages as $file) {
            $path = $file->store('products', 'public');

            $product->images()->create([
                'path' => $path,
            ]);
        }

        // Jangan kosongkan inspected_at dan inspected_by.
        // Keduanya menandakan produk pernah diperiksa admin.

        return response()->json([
            'message' => 'Produk berhasil dikirim ulang untuk pemeriksaan.',
            'product' => $product->fresh()->load('images'),
        ]);
    }


    // Admin: setujui produk setelah dikurasi
    public function publish(Request $request, Product $product)
    {
        abort_unless($request->user()->role === 'admin', 403, 'Hanya admin yang boleh mengurasi produk');

        $product->update(['status' => 'published']);

        return $product;
    }
}
