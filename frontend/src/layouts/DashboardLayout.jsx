import { useLocation } from 'react-router-dom'
import Sidebar from '../components/Sidebar'
import DashboardHeader from '../components/DashboardHeader'

export default function DashboardLayout({ children }) {
  return (
    <div style={{display:'flex', minHeight:'100vh'}}>
      <Sidebar />
      <div style={{flex:1, display:'flex', flexDirection:'column', background:'#F5F7FB', overflow:'hidden'}}>
        <DashboardHeader />
        <main style={{flex:1, padding:'24px', overflowY:'auto'}}>{children}</main>
      </div>
    </div>
  )
}
