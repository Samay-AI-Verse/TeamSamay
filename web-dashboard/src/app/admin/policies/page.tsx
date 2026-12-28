"use client";

import React from "react";
import { useQuery } from "@tanstack/react-query";
import { api } from "@/lib/api";
import { AdminShell } from "@/components/AdminShell";
import { PolicyGateBadge } from "@/components/Badges";

export default function AdminPoliciesPage() {
  const catsQ = useQuery({ queryKey: ["categories"], queryFn: api.listCategories });
  const deptsQ = useQuery({ queryKey: ["departments"], queryFn: api.listDepartments });

  return (
    <AdminShell
      requiredRoles={["ADMIN"]}
      title="Policies & Routing Directory"
      subtitle="Single Source of Truth governing SLA deadlines, sensitive escalation, and identity protection"
    >
      <div className="space-y-5">
        <section className="overflow-hidden rounded-[16px] border border-[#edf1f7] bg-[#f7f9fc]">
          <div className="border-b border-[#e6dfd4] px-5 py-3">
            <h2 className="text-sm font-bold text-[#14161a]">
              Category Policy Rules ({catsQ.data?.length ?? 0})
            </h2>
          </div>
          <div className="no-scrollbar overflow-x-auto">
            <table className="min-w-full divide-y divide-[#e6dfd4] text-left text-xs">
              <thead className="bg-[#f4f6f9] font-mono text-[10px] uppercase text-[#6e7682]">
                <tr>
                  <th className="px-4 py-2.5">ID</th>
                  <th className="px-4 py-2.5">Category / Subcategory</th>
                  <th className="px-4 py-2.5">Dept</th>
                  <th className="px-4 py-2.5">SLA</th>
                  <th className="px-4 py-2.5">Policy Gate</th>
                  <th className="px-4 py-2.5">Auto-Resolve</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[#ece6dc]">
                {catsQ.data?.map((c) => (
                  <tr key={c.category_id} className="hover:bg-[#f4f6f9]/60">
                    <td className="px-4 py-2.5 font-mono font-bold text-[#14161a]">
                      {c.category_id}
                    </td>
                    <td className="px-4 py-2.5">
                      <div className="font-semibold text-[#14161a]">{c.category}</div>
                      <div className="text-[#6e7682]">{c.subcategory}</div>
                    </td>
                    <td className="px-4 py-2.5 font-mono text-[#374151]">
                      {c.responsible_department_id}
                    </td>
                    <td className="px-4 py-2.5 font-mono text-[#374151]">{c.sla_days}d</td>
                    <td className="px-4 py-2.5">
                      <PolicyGateBadge sensitive={c.sensitive} identityHiding={c.identity_hiding} />
                    </td>
                    <td className="px-4 py-2.5 font-medium text-[#1f2937]">
                      {c.auto_resolution_allowed ? "Allowed" : "Blocked (Mandatory HITL)"}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </section>

        <section className="overflow-hidden rounded-[16px] border border-[#edf1f7] bg-[#f7f9fc]">
          <div className="border-b border-[#e6dfd4] px-5 py-3">
            <h2 className="text-sm font-bold text-[#14161a]">
              Department Routing Channels ({deptsQ.data?.length ?? 0})
            </h2>
          </div>
          <div className="no-scrollbar overflow-x-auto">
            <table className="min-w-full divide-y divide-[#e6dfd4] text-left text-xs">
              <thead className="bg-[#f4f6f9] font-mono text-[10px] uppercase text-[#6e7682]">
                <tr>
                  <th className="px-4 py-2.5">ID</th>
                  <th className="px-4 py-2.5">Department</th>
                  <th className="px-4 py-2.5">Mock Webhook</th>
                  <th className="px-4 py-2.5">Demo Email</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[#ece6dc]">
                {deptsQ.data?.map((d) => (
                  <tr key={d.department_id} className="hover:bg-[#f4f6f9]/60">
                    <td className="px-4 py-2.5 font-mono font-bold text-[#14161a]">
                      {d.department_id}
                    </td>
                    <td className="px-4 py-2.5 font-semibold text-[#14161a]">
                      {d.department_name}
                    </td>
                    <td className="px-4 py-2.5 font-mono text-[#374151]">{d.mock_webhook_id}</td>
                    <td className="px-4 py-2.5 font-mono text-[#6e7682]">{d.contact_email_demo}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </section>
      </div>
    </AdminShell>
  );
}
