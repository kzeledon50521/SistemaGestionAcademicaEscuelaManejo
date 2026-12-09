import { CommonModule } from '@angular/common';
import { ChangeDetectorRef, Component, DestroyRef, HostListener, OnInit } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { FormsModule } from '@angular/forms';
import { Aprendiz } from '../../models/aprendiz.model';
import { Evaluacion, SeguimientoAprendiz } from '../../models/evaluacion.model';
import { Instructor } from '../../models/instructor.model'; // <-- Tu nuevo modelo de instructor
import { EvaluacionService } from '../../services/evaluacion.service';
import { AprendizService } from '../../services/aprendiz.service';
import { InstructorService } from '../../services/instructor.service'; // <-- Tu nuevo servicio de instructor

@Component({
  selector: 'app-evaluaciones',
  imports: [CommonModule, FormsModule],
  templateUrl: './evaluaciones.html',
  styleUrl: './evaluaciones.scss',
})
export class Evaluaciones implements OnInit {
  evaluacion: Evaluacion = this.nuevaEvaluacion();
  
  aprendices: Aprendiz[] = [];
  instructores: Instructor[] = []; // <-- Cambiado al modelo de Instructor completo
  seguimientos: SeguimientoAprendiz[] = [];

  aprendizSeleccionado: Aprendiz = this.nuevoAprendiz();
  
  busquedaAprendiz = '';
  busquedaInstructor = '';

  mostrarAprendices = false;
  mostrarInstructores = false;
  cargandoInstructores = false;

  mensaje = '';
  errorAprendices = '';
  tipoMensaje: 'exito' | 'error' | '' = '';

  filtros = {
    aprendiz: '',
    evaluaciones: '',
    promedio: '',
    sesionesCompletadas: '',
    indicePreparacion: '',
    estado: '',
    areasPendientes: ''
  };

  ordenCampo: keyof SeguimientoAprendiz | '' = '';
  ordenAscendente = true;

  paginaActual = 1;
  tamanoPagina = 5;

  fechaMaxima = this.obtenerFechaActual();

  constructor(
    private evaluacionService: EvaluacionService,
    private aprendizService: AprendizService,
    private instructorService: InstructorService, // <-- Inyectamos el servicio directo
    private destroyRef: DestroyRef,
    private cdr: ChangeDetectorRef,
  ) {}

  ngOnInit(): void {
    this.cargarDatosIniciales();
    this.cargarSeguimiento();
  }

  cargarDatosIniciales(): void {
    // 1. Cargar lista de aprendices
    this.aprendizService
      .obtenerAprendices()
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (respuesta) => {
          this.aprendices = respuesta;
          this.cdr.markForCheck();
        },
        error: () => {
          this.errorAprendices = 'No fue posible cargar la lista de aprendices.';
          this.cdr.markForCheck();
        },
      });

    // 2. Cargar instructores directamente sin requerir zona
    this.cargandoInstructores = true;
    this.instructorService
      .obtenerInstructores()
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (respuesta) => {
          this.instructores = respuesta;
          this.cargandoInstructores = false;
          this.cdr.markForCheck();
        },
        error: () => {
          this.cargandoInstructores = false;
          this.mostrarError('No fue posible cargar la lista de instructores.');
        },
      });
  }

  cargarSeguimiento(): void {
    this.evaluacionService
      .obtenerSeguimientoAprendices()
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (respuesta) => {
          this.seguimientos = respuesta;
          this.cdr.markForCheck();
        },
        error: () => {
          this.mostrarError('No fue posible cargar el seguimiento de aprendices.');
        }
      });
  }

  private obtenerFechaActual(): string {
    const partes = new Intl.DateTimeFormat('en-US', {
      timeZone: 'America/Costa_Rica',
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
    }).formatToParts(new Date());
    const valor = (tipo: string) => partes.find((parte) => parte.type === tipo)?.value ?? '';
    return `${valor('year')}-${valor('month')}-${valor('day')}`;
  }

  get aprendicesFiltrados(): Aprendiz[] {
    const texto = this.busquedaAprendiz.trim().toLowerCase();
    return this.aprendices.filter((item) => item.nombreCompleto.toLowerCase().includes(texto));
  }

  // Filtra usando la interfaz Instructor que tiene 'nombreCompleto'
  get instructoresFiltrados(): Instructor[] {
    const texto = this.busquedaInstructor.trim().toLowerCase();
    return this.instructores.filter((item) => item.nombreCompleto.toLowerCase().includes(texto));
  }

  seleccionarAprendiz(aprendiz: Aprendiz): void {
    this.busquedaAprendiz = aprendiz.nombreCompleto;
    this.mostrarAprendices = false;
    this.aprendizSeleccionado = aprendiz;
    this.evaluacion.idAprendiz = aprendiz.idAprendiz!;
  }

  buscarInstructor(): void {
    this.mostrarInstructores = true;
  }

  seleccionarInstructor(instructor: Instructor): void {
    this.busquedaInstructor = instructor.nombreCompleto;
    this.mostrarInstructores = false;
    this.evaluacion.idInstructor = instructor.idInstructor!;
  }

  @HostListener('document:click')
  cerrarSelectores(): void {
    this.mostrarAprendices = false;
    this.mostrarInstructores = false;
  }

  get seguimientosFiltrados(): SeguimientoAprendiz[] {
    let resultado = this.seguimientos.filter((item) =>
      item.aprendiz.toLowerCase().includes(this.filtros.aprendiz.toLowerCase()) &&
      String(item.evaluaciones).includes(this.filtros.evaluaciones) &&
      String(item.promedio).includes(this.filtros.promedio) &&
      String(item.sesionesCompletadas).includes(this.filtros.sesionesCompletadas) &&
      String(item.indicePreparacion ?? '').includes(this.filtros.indicePreparacion) &&
      (item.estado ?? '').toLowerCase().includes(this.filtros.estado.toLowerCase()) &&
      (item.areasPendientes ?? 'Ninguna').toLowerCase().includes(this.filtros.areasPendientes.toLowerCase())
    );

    if (this.ordenCampo) {
      const campo = this.ordenCampo;
      resultado = [...resultado].sort((a, b) => {
        const valA = a[campo] ?? '';
        const valB = b[campo] ?? '';
        const comparacion = String(valA).localeCompare(
          String(valB),
          'es',
          { numeric: true, sensitivity: 'base' }
        );
        return this.ordenAscendente ? comparacion : -comparacion;
      });
    }

    return resultado;
  }

  get seguimientosPaginados(): SeguimientoAprendiz[] {
    const inicio = (this.paginaActual - 1) * this.tamanoPagina;
    return this.seguimientosFiltrados.slice(inicio, inicio + this.tamanoPagina);
  }

  get totalPaginas(): number {
    return Math.max(1, Math.ceil(this.seguimientosFiltrados.length / this.tamanoPagina));
  }

  ordenar(campo: keyof SeguimientoAprendiz): void {
    if (this.ordenCampo === campo) {
      this.ordenAscendente = !this.ordenAscendente;
    } else {
      this.ordenCampo = campo;
      this.ordenAscendente = true;
    }
    this.paginaActual = 1;
  }

  paginaAnterior(): void {
    if (this.paginaActual > 1) {
      this.paginaActual--;
    }
  }

  paginaSiguiente(): void {
    if (this.paginaActual < this.totalPaginas) {
      this.paginaActual++;
    }
  }

  guardarEvaluacion(): void {
    this.mensaje = '';
    this.tipoMensaje = '';

    if (!this.evaluacion.idAprendiz) {
      this.mostrarError('Debe seleccionar un aprendiz.');
      return;
    }
    if (!this.evaluacion.idInstructor) {
      this.mostrarError('Debe seleccionar un instructor.');
      return;
    }
    if (!this.evaluacion.tipoEvaluacion) {
      this.mostrarError('Debe seleccionar el tipo de evaluación.');
      return;
    }
    if (this.evaluacion.nota < 0 || this.evaluacion.nota > 100) {
      this.mostrarError('La nota debe estar en un rango de 0 a 100.');
      return;
    }
    if (!this.evaluacion.fecha) {
      this.mostrarError('Debe seleccionar una fecha.');
      return;
    }
    if (this.evaluacion.fecha > this.fechaMaxima) {
      this.mostrarError('No se pueden registrar evaluaciones con fechas futuras.');
      return;
    }

    this.evaluacionService.insertarEvaluacion(this.evaluacion)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (respuesta) => {
          this.mensaje = respuesta.mensaje || 'Evaluación registrada correctamente.';
          this.tipoMensaje = 'exito';
          this.limpiar();
          this.cargarSeguimiento();
          this.cdr.markForCheck();
        },
        error: (error) => {
          this.mostrarError(error.error?.mensaje ?? 'Ocurrió un error al registrar la evaluación.');
        }
      });
  }

  limpiar(): void {
    this.evaluacion = this.nuevaEvaluacion();
    this.busquedaAprendiz = '';
    this.busquedaInstructor = '';
    this.aprendizSeleccionado = this.nuevoAprendiz();
    this.mensaje = '';
    this.tipoMensaje = '';
  }

  private mostrarError(mensaje: string): void {
    this.mensaje = mensaje;
    this.tipoMensaje = 'error';
    this.cdr.markForCheck();
  }

  private nuevaEvaluacion(): Evaluacion {
    return {
      idAprendiz: 0,
      idInstructor: 0,
      fecha: '',
      tipoEvaluacion: '',
      nota: 0,
      observaciones: ''
    };
  }

  private nuevoAprendiz(): Aprendiz {
    return {
      idAprendiz: 0,
      cedula: '',
      nombreCompleto: '',
      telefono: '',
      correo: '',
      zona: '',
      estado: '',
    };
  }
}