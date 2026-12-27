import React, { useEffect, useState } from 'react';
import { Search, AlertCircle, RefreshCw, X } from 'lucide-react';
import { useDashboard } from '../../hooks/useDashboard';
import { apiClient } from '../../services/api';
import { exportToCsv } from '../../utils/exportToCsv';

interface UserAccount {
  userId: string;
  fullName: string;
  phoneNumber: string;
  role: string;
  isActive: boolean;
  createdAt?: string;
}

interface UserListResponse {
  items: UserAccount[];
  page: number;
  pageSize: number;
  totalCount: number;
  totalPages: number;
}

type UserStatusFilter = 'All' | 'Active' | 'Inactive';

function formatCreatedDate(iso?: string): string {
  if (!iso) return '—';
  const date = new Date(iso);
  if (Number.isNaN(date.getTime())) return '—';
  return new Intl.DateTimeFormat('en-GB', {
    day: 'numeric',
    month: 'short',
    year: 'numeric',
  }).format(date);
}

export const UsersPage: React.FC = () => {
  const { addToast } = useDashboard();

  const [users, setUsers] = useState<UserAccount[]>([]);
  const [totalUsers, setTotalUsers] = useState<number>(0);
  const [searchQuery, setSearchQuery] = useState<string>('');
  const [statusFilter, setStatusFilter] = useState<UserStatusFilter>('All');
  const [currentPage, setCurrentPage] = useState<number>(1);
  const [isLoading, setIsLoading] = useState<boolean>(true);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);

  const pageSize = 5;

  const fetchUsers = (search: string, status: UserStatusFilter, page: number) => {
    setIsLoading(true);
    setErrorMessage(null);

    const isActiveParam =
      status === 'Active' ? true : status === 'Inactive' ? false : undefined;

    apiClient
      .get<UserListResponse>('/admin/users', {
        params: {
          page,
          pageSize,
          search: search.trim() || undefined,
          isActive: isActiveParam,
        },
      })
      .then((res) => {
        const items = Array.isArray(res?.items) ? res.items : [];
        setUsers(items);
        setTotalUsers(typeof res?.totalCount === 'number' ? res.totalCount : items.length);
        setIsLoading(false);
      })
      .catch((err: unknown) => {
        const msg =
          err instanceof Error ? err.message : 'Failed to fetch users from backend.';
        setErrorMessage(msg);
        setUsers([]);
        setTotalUsers(0);
        setIsLoading(false);
      });
  };

  useEffect(() => {
    const controller = new AbortController();
    const isActiveParam =
      statusFilter === 'Active' ? true : statusFilter === 'Inactive' ? false : undefined;

    const timeout = window.setTimeout(() => {
      apiClient
        .get<UserListResponse>('/admin/users', {
          params: {
            page: currentPage,
            pageSize,
            search: searchQuery.trim() || undefined,
            isActive: isActiveParam,
          },
          signal: controller.signal,
        })
        .then((res) => {
          if (!controller.signal.aborted) {
            const items = Array.isArray(res?.items) ? res.items : [];
            setUsers(items);
            setTotalUsers(typeof res?.totalCount === 'number' ? res.totalCount : items.length);
            setErrorMessage(null);
            setIsLoading(false);
          }
        })
        .catch((err: unknown) => {
          if (!controller.signal.aborted) {
            const msg =
              err instanceof Error ? err.message : 'Failed to fetch users from backend.';
            setErrorMessage(msg);
            setUsers([]);
            setTotalUsers(0);
            setIsLoading(false);
          }
        });
    }, 200);

    return () => {
      window.clearTimeout(timeout);
      controller.abort();
    };
  }, [searchQuery, statusFilter, currentPage]);

  const handleSearchChange = (value: string) => {
    setSearchQuery(value);
    setCurrentPage(1);
    setIsLoading(true);
  };

  const handleStatusChange = (status: UserStatusFilter) => {
    setStatusFilter(status);
    setCurrentPage(1);
    setIsLoading(true);
  };

  const handleExport = () => {
    try {
      exportToCsv(
        `tealedger_users_${new Date().toISOString().split('T')[0]}.csv`,
        users.map((u) => ({
          UserId: u.userId,
          FullName: u.fullName,
          PhoneNumber: u.phoneNumber,
          Role: u.role,
          Status: u.isActive ? 'Active' : 'Inactive',
          CreatedAt: formatCreatedDate(u.createdAt),
        }))
      );
      addToast({
        type: 'success',
        title: 'Users List Exported',
        message: 'Login accounts table has been exported as CSV.',
      });
    } catch {
      addToast({
        type: 'error',
        title: 'Export Failed',
        message: 'Unable to export users list at this time.',
      });
    }
  };

  const handleToggleStatus = async (user: UserAccount) => {
    const nextIsActive = !user.isActive;
    try {
      await apiClient.patch(`/admin/users/${user.userId}/status`, {
        isActive: nextIsActive,
      });
      setUsers((prev) =>
        prev.map((u) =>
          u.userId === user.userId ? { ...u, isActive: nextIsActive } : u
        )
      );
      addToast({
        type: 'info',
        title: 'User Status Updated',
        message: `${user.fullName} is now ${nextIsActive ? 'Active' : 'Inactive'}.`,
      });
    } catch (err: unknown) {
      addToast({
        type: 'error',
        title: 'Update Failed',
        message:
          err instanceof Error
            ? err.message
            : `Could not update status for ${user.fullName}.`,
      });
    }
  };

  const startRecord = totalUsers === 0 ? 0 : (currentPage - 1) * pageSize + 1;
  const endRecord = Math.min(currentPage * pageSize, totalUsers);
  const totalPages = Math.max(1, Math.ceil(totalUsers / pageSize));

  return (
    <div className="w-full p-4 sm:p-6 lg:p-8 flex flex-col justify-start items-start gap-6 font-['Inter',sans-serif]">
      {/* Backend Error Banner */}
      {errorMessage && (
        <div className="w-full p-4 rounded-xl border border-amber-200 bg-amber-50/90 text-amber-900 flex items-center justify-between text-xs sm:text-sm animate-in fade-in duration-200">
          <div className="flex items-center gap-2.5">
            <AlertCircle className="size-4 sm:size-5 text-amber-700 shrink-0" />
            <div>
              <span className="font-semibold">Error:</span> {errorMessage}
            </div>
          </div>
          <button
            type="button"
            onClick={() => fetchUsers(searchQuery, statusFilter, currentPage)}
            disabled={isLoading}
            className="px-3 py-1.5 bg-amber-200/60 hover:bg-amber-200 text-amber-900 rounded-lg font-medium text-xs flex items-center gap-1.5 transition-colors cursor-pointer disabled:opacity-50"
          >
            <RefreshCw className={`size-3.5 ${isLoading ? 'animate-spin' : ''}`} />
            Retry
          </button>
        </div>
      )}

      {/* 1. Header (Title, Subtitle & Action Button) */}
      <div className="self-stretch flex flex-col sm:flex-row justify-between items-start sm:items-center gap-4 overflow-hidden">
        <div className="flex-1 flex flex-col justify-start items-start gap-1 overflow-hidden">
          <h1 className="self-stretch justify-start text-text-primary text-2xl sm:text-3xl font-bold font-['Inter'] tracking-tight">
            Users
          </h1>
          <div className="self-stretch justify-start text-text-secondary text-xs sm:text-sm font-normal font-['Inter']">
            View login accounts and their roles
          </div>
        </div>

        <div className="flex items-center gap-3 shrink-0 w-full sm:w-auto">
          <button
            type="button"
            onClick={handleExport}
            disabled={users.length === 0}
            className="flex-1 sm:flex-initial px-4 sm:px-5 py-3 sm:py-3.5 bg-surface-card rounded-xl outline outline-[1.50px] outline-offset-[-1.50px] outline-border-default hover:bg-slate-50 active:bg-slate-100 disabled:opacity-50 flex justify-center items-center gap-2 cursor-pointer transition-colors shadow-xs"
          >
            <span className="text-brand-primary text-sm sm:text-base font-semibold font-['Inter']">
              Export
            </span>
          </button>
        </div>
      </div>

      {/* 2. Search & Status Filter Bar */}
      <div className="self-stretch flex flex-col sm:flex-row justify-between items-stretch sm:items-center gap-3 overflow-hidden">
        {/* Search Bar */}
        <div className="flex-1 px-3.5 py-2.5 bg-surface-card rounded-xl outline outline-1 outline-offset-[-1px] outline-border-default flex justify-start items-center gap-2 overflow-hidden shadow-xs focus-within:ring-2 focus-within:ring-emerald-200">
          <Search className="size-4 text-text-secondary shrink-0" />
          <input
            type="text"
            aria-label="Search users by name or phone number"
            value={searchQuery}
            onChange={(e) => handleSearchChange(e.target.value)}
            placeholder="Search by name or phone number"
            className="flex-1 justify-start text-text-primary placeholder:text-text-secondary text-xs sm:text-sm font-normal font-['Inter'] bg-transparent outline-none border-none focus:ring-0"
          />
          {searchQuery && (
            <button
              type="button"
              onClick={() => handleSearchChange('')}
              className="text-slate-400 hover:text-slate-600 p-0.5 cursor-pointer"
            >
              <X className="size-3.5" />
            </button>
          )}
        </div>

        {/* Filter Pills: All / Active / Inactive */}
        <div className="flex items-center gap-2 shrink-0 overflow-x-auto pb-1 sm:pb-0">
          {(['All', 'Active', 'Inactive'] as const).map((status) => (
            <button
              key={status}
              type="button"
              onClick={() => handleStatusChange(status)}
              className={`px-3.5 py-2 rounded-[999px] flex justify-start items-start overflow-hidden text-xs font-semibold font-['Inter'] cursor-pointer transition-all ${
                statusFilter === status
                  ? 'bg-brand-primary text-text-on-primary shadow-xs'
                  : 'bg-surface-card outline outline-1 outline-offset-[-1px] outline-border-default text-text-secondary hover:text-text-primary hover:bg-slate-50'
              }`}
            >
              {status}
            </button>
          ))}
        </div>
      </div>

      {/* 3. Users Data Table */}
      <div className="self-stretch bg-surface-card rounded-2xl outline outline-1 outline-offset-[-1px] outline-border-default flex flex-col justify-start items-start overflow-hidden shadow-xs">
        <div className="w-full overflow-x-auto">
          <div className="min-w-[700px] w-full">
            {/* Table Header */}
            <div className="self-stretch px-5 py-3 bg-surface-muted flex justify-start items-center gap-4 overflow-hidden border-b border-border-default">
              <div className="w-52 justify-start text-text-secondary text-xs font-semibold font-['Inter']">
                Name
              </div>
              <div className="w-40 justify-start text-text-secondary text-xs font-semibold font-['Inter']">
                Phone number
              </div>
              <div className="w-32 justify-start text-text-secondary text-xs font-semibold font-['Inter']">
                Role
              </div>
              <div className="w-32 justify-start text-text-secondary text-xs font-semibold font-['Inter']">
                Created
              </div>
              <div className="flex-1 justify-start text-text-secondary text-xs font-semibold font-['Inter']">
                Status
              </div>
            </div>

            {/* Table Rows */}
            {isLoading && users.length === 0 ? (
              <div className="p-8 text-center text-text-secondary text-sm">
                Loading users from database...
              </div>
            ) : users.length === 0 ? (
              <div className="p-8 text-center text-text-secondary text-sm">
                No users found matching your criteria.
              </div>
            ) : (
              users.map((user) => (
                <div
                  key={user.userId}
                  className="self-stretch px-5 py-3 border-b border-border-default flex justify-start items-center gap-4 overflow-hidden hover:bg-slate-50/80 transition-colors"
                >
                  <div className="w-52 justify-start text-text-primary text-xs font-medium font-['Inter'] truncate">
                    {user.fullName}
                  </div>
                  <div className="w-40 justify-start text-text-primary text-xs font-normal font-['Inter'] tabular-nums truncate">
                    {user.phoneNumber}
                  </div>
                  <div className="w-32 justify-start text-text-primary text-xs font-normal font-['Inter'] truncate">
                    {user.role}
                  </div>
                  <div className="w-32 justify-start text-text-primary text-xs font-normal font-['Inter'] truncate">
                    {formatCreatedDate(user.createdAt)}
                  </div>
                  <div className="flex-1 flex justify-start items-start overflow-hidden">
                    <button
                      type="button"
                      onClick={() => handleToggleStatus(user)}
                      title="Click to toggle status"
                      className="cursor-pointer"
                    >
                      {user.isActive ? (
                        <div
                          data-status="success"
                          className="px-2.5 py-1 bg-status-success-bg rounded-[999px] flex justify-start items-center hover:opacity-80 transition-opacity"
                        >
                          <span className="justify-start text-status-success text-xs font-semibold font-['Inter']">
                            ✓ Active
                          </span>
                        </div>
                      ) : (
                        <div
                          data-status="neutral"
                          className="px-2.5 py-1 bg-status-neutral-bg rounded-[999px] flex justify-start items-center hover:opacity-80 transition-opacity"
                        >
                          <span className="justify-start text-status-neutral text-xs font-semibold font-['Inter']">
                            ● Inactive
                          </span>
                        </div>
                      )}
                    </button>
                  </div>
                </div>
              ))
            )}
          </div>
        </div>

        {/* Pagination Footer */}
        <div className="self-stretch px-5 py-3 flex justify-between items-center gap-2 overflow-hidden bg-white">
          <div className="flex-1 justify-start text-text-secondary text-xs font-normal font-['Inter']">
            Showing {startRecord}–{endRecord} of {totalUsers.toLocaleString()}
          </div>
          <div className="flex items-center gap-2">
            <button
              type="button"
              onClick={() => {
                setCurrentPage((prev) => Math.max(prev - 1, 1));
                setIsLoading(true);
              }}
              disabled={currentPage <= 1}
              className={`px-3.5 py-2 rounded-[10px] outline outline-1 outline-offset-[-1px] outline-border-default flex justify-start items-start overflow-hidden text-brand-primary text-xs font-semibold font-['Inter'] transition-colors ${
                currentPage <= 1
                  ? 'opacity-40 cursor-not-allowed'
                  : 'hover:bg-slate-50 cursor-pointer active:bg-slate-100'
              }`}
            >
              Previous
            </button>
            <button
              type="button"
              onClick={() => {
                setCurrentPage((prev) => Math.min(prev + 1, totalPages));
                setIsLoading(true);
              }}
              disabled={currentPage >= totalPages}
              className={`px-3.5 py-2 rounded-[10px] outline outline-1 outline-offset-[-1px] outline-border-default flex justify-start items-start overflow-hidden text-brand-primary text-xs font-semibold font-['Inter'] transition-colors ${
                currentPage >= totalPages
                  ? 'opacity-40 cursor-not-allowed'
                  : 'hover:bg-slate-50 cursor-pointer active:bg-slate-100'
              }`}
            >
              Next
            </button>
          </div>
        </div>
      </div>
    </div>
  );
};

export default UsersPage;
