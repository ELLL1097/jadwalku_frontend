enum StatusJadwal { live, selesai, akanDatang }

class Jadwal {
  final String namaMapel;
  final String pengajar; // Guru / Dosen
  final String ruangan;
  final String jamMulai;
  final String jamSelesai;
  final StatusJadwal status;

  Jadwal({
    required this.namaMapel,
    required this.pengajar,
    required this.ruangan,
    required this.jamMulai,
    required this.jamSelesai,
    required this.status,
  });
}

// Data Dummy untuk Uji Coba Tampilan Beranda
List<Jadwal> dummyJadwalHarian = [
  Jadwal(
    namaMapel: 'Pemrograman Web & Mobile',
    pengajar: 'Dr. Aris, M.Kom',
    ruangan: 'Lab Komputer 2',
    jamMulai: '08:00',
    jamSelesai: '09:40',
    status: StatusJadwal.selesai,
  ),
  Jadwal(
    namaMapel: 'Basis Data Lanjut',
    pengajar: 'Fitriani, S.T., M.T.',
    ruangan: 'Ruang A.301',
    jamMulai: '10:00',
    jamSelesai: '11:40',
    status: StatusJadwal.live,
  ),
  Jadwal(
    namaMapel: 'Sistem Informasi Manajemen',
    pengajar: 'Hendra Gunawan, M.Sc',
    ruangan: 'Ruang B.102',
    jamMulai: '13:00',
    jamSelesai: '14:40',
    status: StatusJadwal.akanDatang,
  ),
  Jadwal(
    namaMapel: 'Bahasa Inggris Teknolgi',
    pengajar: 'Sarah Amalia, M.Pd',
    ruangan: 'Ruang B.204',
    jamMulai: '15:00',
    jamSelesai: '16:40',
    status: StatusJadwal.akanDatang,
  ),
];
