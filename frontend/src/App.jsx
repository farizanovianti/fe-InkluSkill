import { Routes, Route, Navigate } from 'react-router-dom'
import PublicLayout from './layouts/PublicLayout'
import DashboardLayout from './layouts/DashboardLayout'
import MobileLayout from './layouts/MobileLayout'
import ProtectedRoute from './components/ProtectedRoute'
import { useAuth } from './context/AuthContext'

import Landing from './pages/Landing'
import Login from './pages/auth/Login'
import Register from './pages/auth/Register'

// Guru
import GuruDashboard from './pages/guru/Dashboard'
import GuruSiswa from './pages/guru/DaftarSiswa'
import GuruProfilSiswa from './pages/guru/ProfilSiswa'
import GuruValidasi from './pages/guru/ValidasiKompetensi'
import GuruModul from './pages/guru/ModulAjar'
import GuruPengajuan from './pages/guru/LaporanPengajuan'

// Orang Tua
import OrangtDashboard from './pages/orangtua/Dashboard'
import OrangtAnak from './pages/orangtua/ProfilAnak'
import OrangtJalur from './pages/orangtua/JalurKemandirian'
import OrangtModul from './pages/orangtua/PanduanLatihan'

// Dinas
import DinasDashboard from './pages/dinas/Dashboard'
import DinasSiswa from './pages/dinas/DatabaseABK'
import DinasProfilABK from './pages/dinas/ProfilABK'
import DinasPengajuan from './pages/dinas/Pengajuan'
import DinasPipeline from './pages/dinas/Pipeline'
import DinasMitra from './pages/dinas/KelolaMitra'
import DinasMaster from './pages/dinas/MasterData'

const pub  = (el, transparent = false) => <PublicLayout transparentHeader={transparent}>{el}</PublicLayout>
const dash = (el, roles) => (
  <ProtectedRoute allowedRoles={roles}>
    <DashboardLayout>{el}</DashboardLayout>
  </ProtectedRoute>
)
const mobile = (el, roles) => (
  <ProtectedRoute allowedRoles={roles}>
    <MobileLayout>{el}</MobileLayout>
  </ProtectedRoute>
)

function getDashboardPath(user) {
  if (!user) return '/'
  if (user.role === 'orang_tua') return '/orangtua/dashboard'
  return `/${user.role}/dashboard`
}

export default function App() {
  const { user } = useAuth()

  // redirect ke dashboard jika sudah login
  const guardPublic = (el) => {
    if (user) return <Navigate to={getDashboardPath(user)} replace />
    return el
  }

  return (
    <Routes>
      {/* public - redirect ke dashboard jika sudah login */}
      <Route path="/" element={guardPublic(pub(<Landing />, true))} />
      <Route path="/login" element={guardPublic(<Login />)} />
      <Route path="/register" element={guardPublic(<Register />)} />

      {/* guru */}
      <Route path="/guru/dashboard" element={dash(<GuruDashboard />, ['guru'])} />
      <Route path="/guru/siswa" element={dash(<GuruSiswa />, ['guru'])} />
      <Route path="/guru/siswa/:id" element={dash(<GuruProfilSiswa />, ['guru'])} />
      <Route path="/guru/validasi" element={dash(<GuruValidasi />, ['guru'])} />
      <Route path="/guru/modul" element={dash(<GuruModul />, ['guru'])} />
      <Route path="/guru/pengajuan" element={dash(<GuruPengajuan />, ['guru'])} />

      {/* ortu mobile layout */}
      <Route path="/orangtua/dashboard" element={mobile(<OrangtDashboard />,  ['orang_tua'])} />
      <Route path="/orangtua/anak" element={mobile(<OrangtAnak />, ['orang_tua'])} />
      <Route path="/orangtua/jalur" element={mobile(<OrangtJalur />, ['orang_tua'])} />
      <Route path="/orangtua/modul" element={mobile(<OrangtModul />, ['orang_tua'])} />

      {/* Dinas */}
      <Route path="/dinas/dashboard" element={dash(<DinasDashboard />, ['dinas'])} />
      <Route path="/dinas/siswa" element={dash(<DinasSiswa />, ['dinas'])} />
      <Route path="/dinas/siswa/:id" element={dash(<DinasProfilABK />, ['dinas'])} />
      <Route path="/dinas/pengajuan" element={dash(<DinasPengajuan />,  ['dinas'])} />
      <Route path="/dinas/pipeline" element={dash(<DinasPipeline />,   ['dinas'])} />
      <Route path="/dinas/mitra" element={dash(<DinasMitra />, ['dinas'])} />
      <Route path="/dinas/master" element={dash(<DinasMaster />, ['dinas'])} />

      {/* redirect role ke dashboard masing" */}
      <Route path="/guru" element={<Navigate to="/guru/dashboard" replace />} />
      <Route path="/orangtua" element={<Navigate to="/orangtua/dashboard" replace />} />
      <Route path="/dinas" element={<Navigate to="/dinas/dashboard" replace />} />

      {/* jika login → dashboard, jika tidak → landing */}
      <Route path="*" element={<Navigate to={user ? getDashboardPath(user) : '/'} replace />} />
    </Routes>
  )
}
