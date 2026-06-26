import { useEffect, useState } from 'react'
import api from '../../services/api'

export default function KelolaMitra() {
  const [mitra, setMitra] = useState([])
  const [selected, setSelected] = useState(null)
  const [showForm, setShowForm] = useState(false)
  const [showLow, setShowLow]   = useState(false)
  const [form, setForm] = useState({ nama_perusahaan:'', bidang_usaha:'', kota_kabupaten:'', kontak_pic:'', nomor_telepon:'', email:'' })
  const [lowForm, setLowForm] = useState({ id_mitra:'', id_keterampilan:'', judul_posisi:'', jumlah_posisi:1, deskripsi:'', deadline:'' })
  const [keterampilan, setKeterampilan] = useState([])
  const [saving, setSaving] = useState(false)
  const [loading, setLoading] = useState(true)

  const load = () => {
    Promise.all([
      api.get('/api/dinas/mitra'),
      api.get('/api/dinas/keterampilan'),
    ]).then(([m, k]) => {
      setMitra(m.data.data || [])
      setKeterampilan(k.data.data || [])
    }).finally(() => setLoading(false))
  }

  useEffect(() => { load() }, [])

  const selectMitra = async (m) => {
    const res = await api.get(`/api/dinas/mitra/${m.id_mitra}`)
    setSelected(res.data.data)
  }

  const submitMitra = async e => {
    e.preventDefault()
    setSaving(true)
    try {
      await api.post('/api/dinas/mitra', form)
      setShowForm(false)
      setForm({ nama_perusahaan:'', bidang_usaha:'', kota_kabupaten:'', kontak_pic:'', nomor_telepon:'', email:'' })
      load()
    } catch (err) { alert(err.response?.data?.message || 'Gagal') } finally { setSaving(false) }
  }

  const submitLowongan = async e => {
    e.preventDefault()
    setSaving(true)
    try {
      await api.post('/api/dinas/lowongan', { ...lowForm, id_mitra: selected.id_mitra })
      setShowLow(false)
      selectMitra(selected)
    } catch (err) { alert(err.response?.data?.message || 'Gagal') } finally { setSaving(false) }
  }

  if (loading) return <div className="loading">Memuat...</div>

  return (
    <div>
      <div className="page-header">
        <div><h1 className="page-title">Kelola Mitra Industri</h1>
          <p className="page-subtitle">{mitra.length} mitra aktif</p></div>
        <button className="btn btn-primary" onClick={() => setShowForm(true)}>
          <i className="ri-add-line"></i> Tambah Mitra
        </button>
      </div>

      <div className="grid grid-2" style={{gap:'1.5rem'}}>
        <div style={{display:'flex', flexDirection:'column', gap:'0.75rem'}}>
          {mitra.map(m => (
            <div key={m.id_mitra} className="card mitra-item"
              onClick={() => selectMitra(m)}
              style={{cursor:'pointer', border: selected?.id_mitra === m.id_mitra ? '2px solid var(--primary-color)' : '2px solid transparent'}}>
              <div style={{display:'flex', justifyContent:'space-between', alignItems:'flex-start'}}>
                <div>
                  <div style={{fontWeight:600}}>{m.nama_perusahaan}</div>
                  <div style={{fontSize:'0.85rem', color:'var(--text-light)'}}>{m.bidang_usaha} &bull; {m.kota_kabupaten}</div>
                </div>
                <span className={`badge badge-${m.status === 'aktif' ? 'success' : 'warning'}`}>{m.status}</span>
              </div>
              {m.kontak_pic && <div style={{fontSize:'0.8rem', marginTop:'0.25rem'}}><i className="ri-user-line"></i> {m.kontak_pic} &bull; {m.nomor_telepon}</div>}
            </div>
          ))}
        </div>

        <div>
          {selected ? (
            <div className="card">
              <div style={{display:'flex', justifyContent:'space-between', alignItems:'flex-start', marginBottom:'1rem'}}>
                <div>
                  <h3>{selected.nama_perusahaan}</h3>
                  <p style={{color:'var(--text-light)'}}>{selected.bidang_usaha} &bull; {selected.kota_kabupaten}</p>
                </div>
                <button className="btn btn-sm btn-primary" onClick={() => setShowLow(true)}>
                  <i className="ri-add-line"></i> Tambah Lowongan
                </button>
              </div>

              {selected.email && <p><i className="ri-mail-line"></i> {selected.email}</p>}
              {selected.nomor_telepon && <p><i className="ri-phone-line"></i> {selected.nomor_telepon}</p>}

              <h4 style={{margin:'1rem 0 0.75rem'}}>Lowongan Tersedia</h4>
              {!selected.lowongan?.length ? (
                <p className="empty-state">Belum ada lowongan</p>
              ) : (
                <div style={{display:'flex', flexDirection:'column', gap:'0.5rem'}}>
                  {selected.lowongan.map(l => (
                    <div key={l.id_lowongan} style={{padding:'0.75rem', background:'var(--bg-soft)', borderRadius:8}}>
                      <div style={{display:'flex', justifyContent:'space-between'}}>
                        <span style={{fontWeight:500}}>{l.judul_posisi}</span>
                        <span className={`badge badge-${l.status === 'buka' ? 'success' : 'warning'}`}>{l.status}</span>
                      </div>
                      <div style={{fontSize:'0.8rem', color:'var(--text-light)', marginTop:'0.25rem'}}>
                        {l.nama_keterampilan} &bull; {l.jumlah_posisi} posisi {l.deadline && `&bull; Deadline: ${l.deadline}`}
                      </div>
                    </div>
                  ))}
                </div>
              )}
            </div>
          ) : (
            <div className="card">
              <div className="empty-state">
                <i className="ri-building-line" style={{fontSize:'3rem', color:'var(--extra-light)'}}></i>
                <p>Pilih mitra untuk melihat detail</p>
              </div>
            </div>
          )}
        </div>
      </div>

      {showForm && (
        <div className="modal-overlay" onClick={() => setShowForm(false)}>
          <div className="modal-card" onClick={e => e.stopPropagation()}>
            <div className="modal-header">
              <h3>Tambah Mitra Industri</h3>
              <button onClick={() => setShowForm(false)}><i className="ri-close-line"></i></button>
            </div>
            <form onSubmit={submitMitra}>
              {[['nama_perusahaan','Nama Perusahaan',true],['bidang_usaha','Bidang Usaha',false],['kota_kabupaten','Kota',false],['kontak_pic','Kontak PIC',false],['nomor_telepon','Nomor Telepon',false],['email','Email',false]].map(([n,l,r]) => (
                <div key={n} className="form-group">
                  <label>{l}</label>
                  <input className="form-control" name={n} value={form[n]||''}
                    onChange={e => setForm(f => ({...f, [n]: e.target.value}))} required={r} />
                </div>
              ))}
              <div style={{display:'flex', gap:'0.75rem'}}>
                <button type="button" className="btn btn-outline" onClick={() => setShowForm(false)}>Batal</button>
                <button type="submit" className="btn btn-primary" disabled={saving}>{saving ? 'Menyimpan...' : 'Simpan'}</button>
              </div>
            </form>
          </div>
        </div>
      )}

      {showLow && (
        <div className="modal-overlay" onClick={() => setShowLow(false)}>
          <div className="modal-card" onClick={e => e.stopPropagation()}>
            <div className="modal-header">
              <h3>Tambah Lowongan — {selected?.nama_perusahaan}</h3>
              <button onClick={() => setShowLow(false)}><i className="ri-close-line"></i></button>
            </div>
            <form onSubmit={submitLowongan}>
              <div className="form-group">
                <label>Judul Posisi</label>
                <input className="form-control" value={lowForm.judul_posisi} required
                  onChange={e => setLowForm(f => ({...f, judul_posisi: e.target.value}))} />
              </div>
              <div className="form-group">
                <label>Keterampilan</label>
                <select className="form-control" value={lowForm.id_keterampilan}
                  onChange={e => setLowForm(f => ({...f, id_keterampilan: e.target.value}))}>
                  <option value="">-- Pilih --</option>
                  {keterampilan.map(k => <option key={k.id_keterampilan} value={k.id_keterampilan}>{k.nama_keterampilan}</option>)}
                </select>
              </div>
              <div className="form-group">
                <label>Jumlah Posisi</label>
                <input type="number" className="form-control" min={1} value={lowForm.jumlah_posisi}
                  onChange={e => setLowForm(f => ({...f, jumlah_posisi: e.target.value}))} />
              </div>
              <div className="form-group">
                <label>Deadline</label>
                <input type="date" className="form-control" value={lowForm.deadline}
                  onChange={e => setLowForm(f => ({...f, deadline: e.target.value}))} />
              </div>
              <div className="form-group">
                <label>Deskripsi</label>
                <textarea className="form-control" rows={3} value={lowForm.deskripsi}
                  onChange={e => setLowForm(f => ({...f, deskripsi: e.target.value}))} />
              </div>
              <div style={{display:'flex', gap:'0.75rem'}}>
                <button type="button" className="btn btn-outline" onClick={() => setShowLow(false)}>Batal</button>
                <button type="submit" className="btn btn-primary" disabled={saving}>{saving ? 'Menyimpan...' : 'Simpan'}</button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  )
}
