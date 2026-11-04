// TrueFile Police Admin Dashboard - API Client Service

export const RENDER_BACKEND_URL = "https://smart-fir-backend.onrender.com";
export const LOCAL_BACKEND_URL = "http://localhost:5000";

const DEFAULT_BACKEND_URL = (typeof import.meta !== "undefined" && import.meta.env && import.meta.env.VITE_BACKEND_URL) 
  ? import.meta.env.VITE_BACKEND_URL 
  : RENDER_BACKEND_URL;

export const getApiBaseUrl = () => {
  const saved = localStorage.getItem("truefile_backend_url");
  // If never set or set to older localhost default, migrate to live cloud Render backend
  if (!saved || saved === "http://localhost:5000") {
    localStorage.setItem("truefile_backend_url", DEFAULT_BACKEND_URL);
    return DEFAULT_BACKEND_URL;
  }
  return saved;
};

export const setApiBaseUrl = (url) => {
  let cleaned = url.trim().replace(/\/+$/, "");
  if (!cleaned.startsWith("http://") && !cleaned.startsWith("https://")) {
    cleaned = `http://${cleaned}`;
  }
  localStorage.setItem("truefile_backend_url", cleaned);
  return cleaned;
};

// Generic fetch wrapper with timeout and error handling
async function request(endpoint, options = {}) {
  const baseUrl = getApiBaseUrl();
  const url = `${baseUrl}${endpoint.startsWith('/') ? '' : '/'}${endpoint}`;
  
  const headers = {
    "Accept": "application/json",
    ...options.headers,
  };

  if (options.body && typeof options.body === 'object' && !(options.body instanceof FormData)) {
    headers["Content-Type"] = "application/json";
    options.body = JSON.stringify(options.body);
  }

  const controller = new AbortController();
  const timeoutId = setTimeout(() => controller.abort(), options.timeout || 12000);

  try {
    const res = await fetch(url, {
      ...options,
      headers,
      signal: controller.signal,
    });
    clearTimeout(timeoutId);

    const contentType = res.headers.get("content-type") || "";
    let data;
    if (contentType.includes("application/json")) {
      data = await res.json();
    } else {
      data = await res.text();
    }

    if (!res.ok) {
      const msg = (data && data.message) || (typeof data === "string" ? data : `HTTP ${res.status}: ${res.statusText}`);
      throw new Error(msg);
    }

    return data;
  } catch (err) {
    clearTimeout(timeoutId);
    if (err.name === 'AbortError') {
      throw new Error(`Connection to backend timed out (${url}). Ensure Flask server is running.`);
    }
    throw err;
  }
}

export const ApiService = {
  // Check backend health & version
  async checkHealth() {
    try {
      const res = await request("/", { timeout: 4000 });
      return { online: true, details: res };
    } catch (e) {
      return { online: false, error: e.message };
    }
  },

  // Login
  async login(email, password) {
    return await request("/login", {
      method: "POST",
      body: { email, password },
    });
  },

  // Create default admin if not created
  async createAdmin() {
    return await request("/create_admin", { method: "GET" });
  },

  // Get all FIRs
  async getAllFirs() {
    return await request("/get_all_firs", { method: "GET" });
  },

  // Get single FIR detail
  async getFir(firId) {
    return await request(`/get_fir/${encodeURIComponent(firId)}`, { method: "GET" });
  },

  // Update FIR status (Approved, Rejected, etc.)
  async updateFirStatus(firId, status, remarks = "", officer = "") {
    return await request("/update_fir_status", {
      method: "POST",
      body: {
        fir_id: firId,
        status: status,
        remarks: remarks,
        officer: officer,
      },
    });
  },

  // Get citizen profile & verification data
  async getProfile(email) {
    return await request(`/get_profile/${encodeURIComponent(email)}`, { method: "GET" });
  },

  // Get user list (from /admin/users or fallback)
  async getUsers() {
    try {
      return await request("/admin/users", { method: "GET", timeout: 4000 });
    } catch {
      return [];
    }
  },

  // Get PDF download URL
  getPdfUrl(filename) {
    if (!filename) return null;
    const baseUrl = getApiBaseUrl();
    return `${baseUrl}/pdfs/${filename}`;
  },

  // Get Evidence download URL
  getEvidenceUrl(evidenceId) {
    if (!evidenceId) return null;
    const baseUrl = getApiBaseUrl();
    return `${baseUrl}/evidence/${evidenceId}`;
  },
};

