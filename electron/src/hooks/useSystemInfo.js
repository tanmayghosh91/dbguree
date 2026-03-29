import { useCallback, useEffect, useState } from 'react';
import { apiClient } from './useApi';

export function useSystemInfo() {
  const [ram, setRam] = useState(null);
  const [models, setModels] = useState([]);
  const [llmStatus, setLlmStatus] = useState(null);

  const fetchAll = useCallback(async () => {
    const [ramRes, modelsRes, llmRes] = await Promise.all([
      apiClient.get('/system/ram'),
      apiClient.get('/system/models'),
      apiClient.get('/llm/status'),
    ]);
    if (!ramRes.error) setRam(ramRes.data);
    if (!modelsRes.error) setModels(modelsRes.data || []);
    if (!llmRes.error) setLlmStatus(llmRes.data);
  }, []);

  useEffect(() => { fetchAll(); }, [fetchAll]);

  const triggerDownload = useCallback(async (modelKey) => {
    return apiClient.post(`/system/models/download/${modelKey}`);
  }, []);

  const getDownloadStatus = useCallback(async (modelKey) => {
    return apiClient.get(`/system/models/download/${modelKey}/status`);
  }, []);

  return { ram, models, llmStatus, triggerDownload, getDownloadStatus, refetch: fetchAll };
}
