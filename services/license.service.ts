import { apiClient } from "@/lib/api/client";
import type { GetCustomerLicensesResponse } from "@/types/api";

export const getCustomerLicenses = async (customerId: string) =>
  (
    await apiClient.get<GetCustomerLicensesResponse>(`/api/v1/certificates/customer/${customerId}`, {
      params: { limit: 100 },
    })
  ).data;
