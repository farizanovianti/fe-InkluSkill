import { useState } from 'react'
import { useLocation, useNavigate } from 'react-router-dom'
import { useAuth } from '../context/AuthContext'

const PAGE_TITLES = {
  // guru
  '/guru/dashboard': 'Dashboard',
  '/guru/siswa': 'Daftar Siswa',
  '/guru/validasi': 'Validasi Kompetensi',
  '/guru/heatmap': 'Skill Heatmap',
  '/guru/modul': 'Modul Ajar',
  '/guru/pengajuan': 'Laporan & Pengajuan',
  // dinas
  '/dinas/dashboard': 'Dashboard',
  '/dinas/peta': 'Peta Sebaran ABK',
  '/dinas/siswa':'Database ABK',
  '/dinas/pengajuan':'Pengajuan Masuk',
  '/dinas/pipeline':'Matching & Pipeline',
  '/dinas/mitra': 'Kelola Mitra',
  '/dinas/program': 'Evaluasi Program',
  '/dinas/laporan':'Laporan & Riwayat',
  '/dinas/master': 'Master Data',
}

export default function DashboardHeader() {
  const { user, logout } = useAuth()
  const location = useLocation()
  const navigate = useNavigate()
  const [search, setSearch] = useState('')

  const pageTitle = PAGE_TITLES[location.pathname]
    || Object.entries(PAGE_TITLES).find(([k]) => location.pathname.startsWith(k + '/'))?.[1]
    || 'InkluSkill'

  const handleLogout = () => { logout(); navigate('/login') }

  return (
    <header style={{
      height: 56,
      background: '#fff',
      borderBottom: '1px solid #E5E5E5',
      display: 'flex',
      alignItems: 'center',
      justifyContent: 'space-between',
      padding: '0 24px',
      flexShrink: 0,
      position: 'sticky',
      top: 0,
      zIndex: 50,
    }}>
      {/* judul halaman */}
      <h1 style={{
        fontSize: '1.25rem',
        fontWeight: 600,
        color: '#171717',
        margin: 0,
      }}>{pageTitle}</h1>

      {/* sebelah kanan */}
      <div style={{display:'flex', alignItems:'center', gap:16}}>
        {/* search */}
        <div style={{
          display: 'flex', alignItems: 'center', gap: 8,
          background: '#F5F7FB', border: '1px solid #E5E5E5',
          borderRadius: 8, padding: '0 12px', height: 38, width: 256,
        }}>
          <i className="ri-search-line" style={{color:'#A3A3A3', fontSize:'0.875rem', flexShrink:0}}></i>
          <input
            value={search}
            onChange={e => setSearch(e.target.value)}
            placeholder="Cari siswa atau modul..."
            style={{
              border: 'none', background: 'none', outline: 'none',
              fontSize: '0.8125rem', color: '#374151', width: '100%',
              fontFamily: 'inherit',
            }}
          />
        </div>

        {/* untk avatar */}
        <div style={{
          width: 32, height: 32, borderRadius: '50%',
          background: 'var(--primary-color)', color: '#fff',
          display: 'flex', alignItems: 'center', justifyContent: 'center',
          fontWeight: 700, fontSize: '0.75rem', cursor: 'pointer',
          flexShrink: 0,
        }} title={user?.name}>
          {user?.name?.charAt(0).toUpperCase()}
        </div>
      </div>
    </header>
  )
}
