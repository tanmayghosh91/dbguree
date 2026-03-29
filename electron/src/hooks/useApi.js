/**
 * Base API client wrapping window.api (Electron preload bridge).
 * Returns { data, error, status } for every call.
 * Centralises error extraction so callers never parse raw responses.
 */

const _request = async (method, path, body) => {
  try {
    const result = await window.api.request(method, path, body);
    if (result.error && !result.data) {
      return { data: null, error: result.error, status: result.status ?? 500 };
    }
    const status = result.status ?? 200;
    if (status >= 400) {
      const msg =
        result.data?.detail?.message ||
        result.data?.detail ||
        result.data?.error ||
        `HTTP ${status}`;
      return { data: null, error: msg, status };
    }
    return { data: result.data, error: null, status };
  } catch (err) {
    return { data: null, error: err.message, status: 500 };
  }
};

export const apiClient = {
  get:    (path)        => _request('GET',    path),
  post:   (path, body)  => _request('POST',   path, body),
  put:    (path, body)  => _request('PUT',    path, body),
  delete: (path)        => _request('DELETE', path),
};
