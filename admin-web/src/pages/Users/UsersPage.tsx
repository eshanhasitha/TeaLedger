import { useEffect, useState } from 'react';
import { apiClient } from '../../services/api';

interface UserAccount {
  userId: string;
  fullName: string;
  phoneNumber: string;
  role: string;
  isActive: boolean;
}

interface UserListResponse {
  items: UserAccount[];
  totalCount: number;
  totalPages: number;
}

const pageSize = 20;
const buttonClass = 'rounded-lg border border-[#DCE3DC] px-4 py-2 text-sm font-semibold text-[#0B5D3B] disabled:opacity-40';

export function UsersPage() {
  const [page, setPage] = useState(1);
  const [search, setSearch] = useState('');
  const [result, setResult] = useState<UserListResponse | null>(null);
  const [error, setError] = useState('');

  useEffect(() => {
    const controller = new AbortController();
    const timeout = window.setTimeout(() => {
      apiClient.get<UserListResponse>('/admin/users', {
        params: { page, pageSize, search: search.trim() || undefined },
        signal: controller.signal,
      }).then(
        (data) => { if (!controller.signal.aborted) setResult(data); },
        (reason: unknown) => {
          if (!controller.signal.aborted) {
            setError(reason instanceof Error ? reason.message : 'Unable to load users.');
          }
        },
      );
    }, 250);
    return () => {
      window.clearTimeout(timeout);
      controller.abort();
    };
  }, [page, search]);

  function changePage(nextPage: number) {
    setResult(null);
    setError('');
    setPage(nextPage);
  }

  return (
    <section className="space-y-6 p-5 sm:p-10">
      <header>
        <h1 className="text-3xl font-bold text-[#13231B]">Users</h1>
        <p className="mt-2 text-sm text-gray-600">View login accounts and their roles.</p>
      </header>
      <input
        type="search"
        aria-label="Search users by name or phone number"
        placeholder="Search by name or phone number"
        value={search}
        onChange={(event) => {
          setSearch(event.target.value);
          changePage(1);
        }}
        className="w-full rounded-xl border border-[#DCE3DC] bg-white px-4 py-3 text-sm"
      />
      <div className="overflow-x-auto rounded-xl border border-[#DCE3DC] bg-white">
        {error ? (
          <p role="alert" className="p-5 text-red-700">{error}</p>
        ) : !result ? (
          <p role="status" className="p-5 text-gray-600">Loading users…</p>
        ) : result.items.length === 0 ? (
          <p className="p-5 text-gray-600">No users found.</p>
        ) : (
          <table className="w-full text-left text-sm">
            <thead className="bg-[#F4F6F3]">
              <tr>
                {['Name', 'Phone number', 'Role', 'Status'].map((label) => (
                  <th key={label} scope="col" className="px-5 py-3">{label}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {result.items.map((user) => (
                <tr key={user.userId} className="border-t border-[#DCE3DC]">
                  <td className="px-5 py-4 font-semibold">{user.fullName}</td>
                  <td className="whitespace-nowrap px-5 py-4">{user.phoneNumber}</td>
                  <td className="px-5 py-4">{user.role}</td>
                  <td className="px-5 py-4">{user.isActive ? 'Active' : 'Inactive'}</td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
        {(page > 1 || (result && result.totalPages > 1)) && (
          <div className="flex flex-wrap items-center justify-between gap-3 border-t border-[#DCE3DC] p-4">
            <span className="text-sm text-gray-600">
              Page {page}{result ? ` of ${result.totalPages} · ${result.totalCount} users` : ''}
            </span>
            <div className="flex gap-2">
              <button type="button" className={buttonClass} disabled={page === 1} onClick={() => changePage(page - 1)}>
                Previous
              </button>
              <button type="button" className={buttonClass} disabled={!result || page >= result.totalPages} onClick={() => changePage(page + 1)}>
                Next
              </button>
            </div>
          </div>
        )}
      </div>
    </section>
  );
}
