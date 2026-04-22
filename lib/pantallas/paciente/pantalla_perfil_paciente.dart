import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import '../../database/database_helper.dart';
import '../pantalla_login.dart';

class TabPerfilPaciente extends StatefulWidget {
  final String nombrePaciente;
  final int? pacienteId; // 🟢 Recibe ID del familiar o null si es el dueño
  final VoidCallback onActualizarDashboard;

  const TabPerfilPaciente({
    super.key,
    required this.nombrePaciente,
    this.pacienteId,
    required this.onActualizarDashboard,
  });

  @override
  State<TabPerfilPaciente> createState() => _TabPerfilPacienteState();
}

class _TabPerfilPacienteState extends State<TabPerfilPaciente> {
  bool _cargando = true;
  File? _imagenPerfil;

  // Datos de Estado
  String _tipoDiabetes = '';
  String _alergias = '';
  double _peso = 0.0;
  double _altura = 0.0;
  double _imc = 0.0;
  int limiteHipo = 70;
  int limiteHiper = 180;
  int rangoMin = 80;
  int rangoMax = 130;
  String _emergenciaNombre = '';
  String _emergenciaParentesco = '';
  String _emergenciaTelefono = '';
  String _medicoNombre = '';

  @override
  void initState() {
    super.initState();
    _cargarDatosPerfil();
  }

  // 1. CARGA DE DATOS (Soporta Paciente y Familiar)
  Future<void> _cargarDatosPerfil() async {
    try {
      final db = DatabaseHelper();
      Map<String, dynamic>? paciente;
      Map<String, dynamic>? usuario;

      // 1. Identificamos si es dueño o familiar
      if (widget.pacienteId != null) {
        // Es familiar: buscamos por ID de paciente
        paciente = await db.obtenerPacientePorId(widget.pacienteId!);

        // Solo buscamos usuario si el familiar TIENE una cuenta vinculada
        if (paciente != null && paciente['usuario_id'] != null) {
          usuario = await db.obtenerUsuarioPorId(paciente['usuario_id']);
        }
      } else {
        // Es el dueño: buscamos por sesión activa
        final usuarioId = await db.obtenerSesionActiva();
        if (usuarioId != null) {
          usuario = await db.obtenerUsuarioPorId(usuarioId);
          paciente = await db.obtenerPacientePorUsuario(usuarioId);
        }
      }

      // 2. Si hay datos, llenamos las variables
      if (paciente != null) {
        setState(() {
          _tipoDiabetes = paciente?['tipo_diabetes'] ?? 'No especificado';
          _alergias = paciente?['alergias'] ?? 'Ninguna';
          _peso = (paciente?['peso'] as num?)?.toDouble() ?? 0.0;
          _altura = (paciente?['altura'] as num?)?.toDouble() ?? 0.0;
          _imc = (paciente?['imc'] as num?)?.toDouble() ?? 0.0;
          limiteHipo = (paciente?['limite_hipo'] as num?)?.toInt() ?? 70;
          limiteHiper = (paciente?['limite_hiper'] as num?)?.toInt() ?? 180;
          rangoMin = (paciente?['rango_min'] as num?)?.toInt() ?? 80;
          rangoMax = (paciente?['rango_max'] as num?)?.toInt() ?? 130;
          _emergenciaNombre = paciente?['emergencia_nombre'] ?? '';
          _emergenciaParentesco = paciente?['emergencia_parentesco'] ?? '';
          _emergenciaTelefono = paciente?['emergencia_telefono'] ?? '';
          _medicoNombre = paciente?['medico_nombre'] ?? '';

          if (usuario != null && usuario['foto_perfil'] != null) {
            _imagenPerfil = File(usuario['foto_perfil']);
          }
        });
      }
    } catch (e) {
      debugPrint("Error al cargar perfil: $e");
    } finally {

      if (mounted) {
        setState(() {
          _cargando = false;
        });
      }
    }
  }


  Future<void> _guardarCambiosEnBD(Map<String, dynamic> datosNuevos) async {
    final db = DatabaseHelper();
    if (widget.pacienteId != null) {
      // Es un familiar: usamos el nuevo método por ID
      await db.actualizarPacientePorId(widget.pacienteId!, datosNuevos);
    } else {
      // Es el dueño: usamos el método por usuarioId
      final usuarioId = await db.obtenerSesionActiva();
      if (usuarioId != null) await db.actualizarPaciente(usuarioId, datosNuevos);
    }
    widget.onActualizarDashboard(); // Recarga las métricas del inicio
  }


  void _mostrarDialogoEditarPerfilClinico() {
    final tipoDiabetesCtrl = TextEditingController(text: _tipoDiabetes);
    final alergiasCtrl = TextEditingController(text: _alergias);
    final pesoCtrl = TextEditingController(text: _peso > 0 ? _peso.toString() : '');
    final alturaCtrl = TextEditingController(text: _altura > 0 ? _altura.toString() : '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Editar Perfil Clínico', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1C63BB))),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _crearCampoEdicion('Tipo de Diabetes', tipoDiabetesCtrl),
              const SizedBox(height: 10),
              _crearCampoEdicion('Alergias', alergiasCtrl),
              const SizedBox(height: 10),
              _crearCampoEdicion('Peso (kg)', pesoCtrl, esNumero: true),
              const SizedBox(height: 10),
              _crearCampoEdicion('Altura (cm)', alturaCtrl, esNumero: true),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              double nPeso = double.tryParse(pesoCtrl.text) ?? _peso;
              double nAltura = double.tryParse(alturaCtrl.text) ?? _altura;
              double nImc = (nPeso > 0 && nAltura > 0) ? nPeso / ((nAltura/100)*(nAltura/100)) : 0;

              await _guardarCambiosEnBD({
                'tipo_diabetes': tipoDiabetesCtrl.text,
                'alergias': alergiasCtrl.text,
                'peso': nPeso,
                'altura': nAltura,
                'imc': nImc,
              });

              setState(() {
                _tipoDiabetes = tipoDiabetesCtrl.text; _alergias = alergiasCtrl.text;
                _peso = nPeso; _altura = nAltura; _imc = nImc;
              });
              Navigator.pop(context);
            },
            child: const Text('Guardar'),
          )
        ],
      ),
    );
  }

  void _mostrarDialogoEditarParametros() {
    final hipoCtrl = TextEditingController(text: limiteHipo.toString());
    final hiperCtrl = TextEditingController(text: limiteHiper.toString());
    final rMinCtrl = TextEditingController(text: rangoMin.toString());
    final rMaxCtrl = TextEditingController(text: rangoMax.toString());

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Editar Parámetros', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1C63BB))),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _crearCampoEdicion('Límite Hipoglucemia', hipoCtrl, esNumero: true),
              const SizedBox(height: 10),
              _crearCampoEdicion('Límite Hiperglucemia', hiperCtrl, esNumero: true),
              const SizedBox(height: 10),
              _crearCampoEdicion('Rango Mínimo', rMinCtrl, esNumero: true),
              const SizedBox(height: 10),
              _crearCampoEdicion('Rango Máximo', rMaxCtrl, esNumero: true),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              int nHipo = int.tryParse(hipoCtrl.text) ?? limiteHipo;
              int nHiper = int.tryParse(hiperCtrl.text) ?? limiteHiper;
              int nRMin = int.tryParse(rMinCtrl.text) ?? rangoMin;
              int nRMax = int.tryParse(rMaxCtrl.text) ?? rangoMax;

              await _guardarCambiosEnBD({
                'limite_hipo': nHipo,
                'limite_hiper': nHiper,
                'rango_min': nRMin,
                'rango_max': nRMax,
              });

              setState(() {
                limiteHipo = nHipo; limiteHiper = nHiper;
                rangoMin = nRMin; rangoMax = nRMax;
              });
              Navigator.pop(context);
            },
            child: const Text('Guardar'),
          )
        ],
      ),
    );
  }

  void _mostrarDialogoEditarSeguridad() {
    final emNombreCtrl = TextEditingController(text: _emergenciaNombre);
    final emParentescoCtrl = TextEditingController(text: _emergenciaParentesco);
    final emTelefonoCtrl = TextEditingController(text: _emergenciaTelefono);
    final medicoCtrl = TextEditingController(text: _medicoNombre);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Editar Seguridad', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1C63BB))),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _crearCampoEdicion('Contacto Emergencia', emNombreCtrl),
              const SizedBox(height: 10),
              _crearCampoEdicion('Parentesco', emParentescoCtrl),
              const SizedBox(height: 10),
              _crearCampoEdicion('Teléfono', emTelefonoCtrl, esNumero: true),
              const SizedBox(height: 10),
              _crearCampoEdicion('Médico Tratante', medicoCtrl),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              await _guardarCambiosEnBD({
                'emergencia_nombre': emNombreCtrl.text,
                'emergencia_parentesco': emParentescoCtrl.text,
                'emergencia_telefono': emTelefonoCtrl.text,
                'medico_nombre': medicoCtrl.text,
              });

              setState(() {
                _emergenciaNombre = emNombreCtrl.text;
                _emergenciaParentesco = emParentescoCtrl.text;
                _emergenciaTelefono = emTelefonoCtrl.text;
                _medicoNombre = medicoCtrl.text;
              });
              Navigator.pop(context);
            },
            child: const Text('Guardar'),
          )
        ],
      ),
    );
  }

  // --- MÉTODOS DE IMAGEN (INALTERADOS) ---
  Future<void> _seleccionarImagen(ImageSource origen) async {
    final picker = ImagePicker();
    final foto = await picker.pickImage(source: origen);
    if (foto != null) {
      final db = DatabaseHelper();
      final id = await db.obtenerSesionActiva();
      if (id != null) await db.actualizarFotoPerfil(id, foto.path);
      setState(() => _imagenPerfil = File(foto.path));
      widget.onActualizarDashboard();
    }
  }

  void _mostrarOpcionesImagen() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (c) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(leading: const Icon(Icons.photo), title: const Text('Galería'), onTap: () { Navigator.pop(c); _seleccionarImagen(ImageSource.gallery); }),
            ListTile(leading: const Icon(Icons.camera), title: const Text('Cámara'), onTap: () { Navigator.pop(c); _seleccionarImagen(ImageSource.camera); }),
          ],
        ),
      ),
    );
  }

  // --- UI PRINCIPAL (TU DISEÑO ORIGINAL) ---
  @override
  Widget build(BuildContext context) {
    if (_cargando) return const Center(child: CircularProgressIndicator());

    return SingleChildScrollView(
      padding: const EdgeInsets.all(25.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Mi Perfil', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Colors.black)),
          const SizedBox(height: 30),

          Center(
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 60,
                  backgroundColor: Colors.grey.shade300,
                  backgroundImage: _imagenPerfil != null ? FileImage(_imagenPerfil!) : null,
                  child: _imagenPerfil == null ? const Icon(Icons.person, size: 60, color: Colors.white) : null,
                ),
                Positioned(
                  bottom: 0, right: 0,
                  child: GestureDetector(
                    onTap: _mostrarOpcionesImagen,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(color: Color(0xFF00D1FF), shape: BoxShape.circle),
                      child: const Icon(Icons.camera_alt, size: 20),
                    ),
                  ),
                )
              ],
            ),
          ),
          const SizedBox(height: 10),
          Center(child: Text(widget.nombrePaciente, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
          const SizedBox(height: 30),

          _crearSeccionPerfil(
              titulo: 'Perfil Clínico',
              icono: Icons.health_and_safety,
              onEdit: _mostrarDialogoEditarPerfilClinico,
              hijos: [
                _crearDatoPerfil(Icons.medical_information, 'Tipo de Diabetes', _tipoDiabetes),
                const Divider(height: 15),
                Row(
                  children: [
                    Expanded(child: _crearDatoPerfil(Icons.monitor_weight, 'Peso', '$_peso kg')),
                    Expanded(child: _crearDatoPerfil(Icons.height, 'Altura', '$_altura cm')),
                  ],
                ),
                const Divider(height: 15),
                _crearDatoPerfil(Icons.calculate, 'IMC', _imc.toStringAsFixed(1)),
              ]
          ),
          const SizedBox(height: 20),

          _crearSeccionPerfil(
              titulo: 'Parámetros de Control',
              icono: Icons.tune,
              onEdit: _mostrarDialogoEditarParametros,
              hijos: [
                _crearDatoPerfil(Icons.arrow_downward, 'Límite Hipo', '< $limiteHipo mg/dL'),
                const Divider(height: 15),
                _crearDatoPerfil(Icons.arrow_upward, 'Límite Hiper', '> $limiteHiper mg/dL'),
                const Divider(height: 15),
                _crearDatoPerfil(Icons.check_circle_outline, 'Rango Objetivo', '$rangoMin - $rangoMax mg/dL'),
              ]
          ),
          const SizedBox(height: 20),

          _crearSeccionPerfil(
              titulo: 'Seguridad',
              icono: Icons.security,
              onEdit: _mostrarDialogoEditarSeguridad,
              hijos: [
                _crearDatoPerfil(Icons.emergency, 'Emergencia', '$_emergenciaNombre ($_emergenciaParentesco)\nTel: $_emergenciaTelefono'),
                const Divider(height: 15),
                _crearDatoPerfil(Icons.local_hospital, 'Médico', _medicoNombre),
              ]
          ),

          if (widget.pacienteId == null) ...[
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () async {
                  await DatabaseHelper().cerrarSesion();
                  Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (c)=>const PantallaLogin()), (r)=>false);
                },
                icon: const Icon(Icons.logout, color: Colors.white),
                label: const Text('Cerrar Sesión', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF4A4A), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
              ),
            ),
          ],
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // --- WIDGETS AUXILIARES (TU DISEÑO ORIGINAL) ---
  Widget _crearSeccionPerfil({required String titulo, required IconData icono, required VoidCallback onEdit, required List<Widget> hijos}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD2D2D2), width: 1.5),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // El uso de Expanded y FittedBox protege el espacio horizontal
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      Icon(icono, color: const Color(0xFF1C63BB)),
                      const SizedBox(width: 10),
                      Text(
                        titulo,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(icon: const Icon(Icons.edit, color: Color(0xFF0C80EB)), onPressed: onEdit)
            ],
          ),
          const SizedBox(height: 15),
          ...hijos
        ],
      ),
    );
  }

  Widget _crearDatoPerfil(IconData icono, String titulo, String valor) {
    return Row(
      children: [
        Container(padding: const EdgeInsets.all(10), decoration: const BoxDecoration(color: Color(0xFFE8F4F8), shape: BoxShape.circle), child: Icon(icono, color: const Color(0xFF1C63BB), size: 20)),
        const SizedBox(width: 15),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(titulo, style: const TextStyle(fontSize: 12, color: Colors.grey)), Text(valor.isEmpty ? '--' : valor, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold))])),
      ],
    );
  }

  Widget _crearCampoEdicion(String label, TextEditingController ctrl, {bool esNumero = false}) {
    return TextField(
      controller: ctrl,
      keyboardType: esNumero ? TextInputType.number : TextInputType.text,
      inputFormatters: esNumero ? [FilteringTextInputFormatter.digitsOnly] : [],
      decoration: InputDecoration(labelText: label, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
    );
  }
}