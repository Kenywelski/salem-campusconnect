<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\StudentRequest;
use App\Http\Resources\StudentResource;
use App\Http\Traits\ApiResponseTrait;
use App\Models\Student;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class StudentController extends Controller
{
    use ApiResponseTrait;

    public function index(Request $request): AnonymousResourceCollection
    {
        $validated = $request->validate([
            'page' => ['sometimes', 'integer', 'min:1'],
            'per_page' => ['sometimes', 'integer', 'min:1'],
            'search' => ['sometimes', 'nullable', 'string', 'max:255'],
        ]);
        $perPage = min((int) ($validated['per_page'] ?? 10), 50);
        $search = trim($validated['search'] ?? '');

        $students = Student::query()
            ->when($search !== '', function (Builder $query) use ($search): void {
                $needle = '%'.mb_strtolower($search).'%';
                $query->where(function (Builder $searchQuery) use ($needle): void {
                    $searchQuery
                        ->whereRaw('LOWER(name) LIKE ?', [$needle])
                        ->orWhereRaw('LOWER(email) LIKE ?', [$needle])
                        ->orWhereRaw('LOWER(course) LIKE ?', [$needle])
                        ->orWhereRaw("LOWER(COALESCE(student_number, '')) LIKE ?", [$needle]);
                });
            })
            ->orderBy('name')
            ->orderBy('id')
            ->paginate($perPage)
            ->appends($request->query());

        return StudentResource::collection($students)->additional([
            'success' => true,
            'message' => 'Students retrieved successfully.',
        ]);
    }

    public function store(StudentRequest $request): StudentResource
    {
        $student = Student::create($request->validated());

        return StudentResource::make($student)->additional([
            'success' => true,
            'message' => 'Student created successfully.',
        ]);
    }

    public function show(Student $student): StudentResource
    {
        return StudentResource::make($student)->additional([
            'success' => true,
            'message' => 'Student retrieved successfully.',
        ]);
    }

    public function update(StudentRequest $request, Student $student): StudentResource
    {
        $student->update($request->validated());

        return StudentResource::make($student->refresh())->additional([
            'success' => true,
            'message' => 'Student updated successfully.',
        ]);
    }

    public function destroy(Student $student): JsonResponse
    {
        $student->delete();

        return $this->successResponse(null, 'Student deleted successfully.');
    }
}
