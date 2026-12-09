import { CommonModule } from '@angular/common';
import { ChangeDetectorRef, Component, DestroyRef } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { Curso } from '../../models/curso.model';
import { Instructor } from '../../models/instructor.model';
import { ReporteFiltros, ReporteResultado } from '../../models/reporte.model';
import { CursoService } from '../../services/curso.service';
import { InstructorService } from '../../services/instructor.service';
import { ReporteService } from '../../services/reporte.service';
import { SearchableSelect } from '../../shared/searchable-select/searchable-select';

@Component({ selector: 'app-reportes', imports: [CommonModule, FormsModule, SearchableSelect], templateUrl: './reportes.html', styleUrl: './reportes.scss' })
export class Reportes {
  tipo = 'evaluaciones'; idCursoPaquete = 0; idInstructor = 0;
  fechaInicio = ''; fechaFin = '';
  cursos: Curso[] = []; instructores: Instructor[] = []; resultados: ReporteResultado[] = [];
  consultando = false; generado = false; exportando = false; error = '';
  filtros = { elemento: '', detalle: '', promedio: '', estado: '', observacion: '' };
  ordenCampo: keyof ReporteResultado | '' = ''; ordenAscendente = true;
  paginaActual = 1; tamanoPagina = 5;
  readonly tipos = [
    { valor: 'seguimiento', etiqueta: 'Seguimiento por aprendiz' },
    { valor: 'instructor', etiqueta: 'Desempeño por instructor' },
    { valor: 'curso', etiqueta: 'Reporte por curso' },
    { valor: 'evaluaciones', etiqueta: 'Evaluaciones realizadas' }
  ];
  constructor(private reporteService: ReporteService, private cursoService: CursoService,
    private instructorService: InstructorService, private cdr: ChangeDetectorRef, private destroyRef: DestroyRef) {
    this.cursoService.obtenerCursos().pipe(takeUntilDestroyed(this.destroyRef)).subscribe({
      next: cursos => { this.cursos = cursos; this.cdr.markForCheck(); },
      error: () => { this.error = 'No se pudo cargar el catálogo de cursos.'; this.cdr.markForCheck(); }
    });
    this.instructorService.obtenerInstructores().pipe(takeUntilDestroyed(this.destroyRef)).subscribe({
      next: instructores => { this.instructores = instructores; this.cdr.markForCheck(); },
      error: () => { this.error = 'No se pudo cargar el catálogo de instructores.'; this.cdr.markForCheck(); }
    });
  }
  cambiarTipo(): void { if (this.tipo === 'curso') this.idInstructor = 0; this.invalidar(); }
  invalidar(): void { this.generado = false; this.resultados = []; this.error = ''; this.paginaActual = 1; }
  generar(): void {
    this.error = '';
    if (this.fechaInicio && this.fechaFin && this.fechaInicio > this.fechaFin) { this.error = 'La fecha inicial no puede superar la fecha final.'; return; }
    const filtros: ReporteFiltros = {
      tipo: this.tipo, idCursoPaquete: this.idCursoPaquete || undefined,
      idInstructor: this.tipo === 'curso' ? undefined : this.idInstructor || undefined,
      fechaInicio: this.fechaInicio || undefined, fechaFin: this.fechaFin || undefined
    };
    this.consultando = true; this.generado = false; this.resultados = [];
    this.reporteService.consultar(filtros).pipe(takeUntilDestroyed(this.destroyRef)).subscribe({
      next: rows => { this.resultados = rows; this.generado = true; this.consultando = false; this.paginaActual = 1; this.cdr.markForCheck(); },
      error: err => { this.consultando = false; this.error = err.error?.mensaje || 'No se pudo generar el reporte.'; this.cdr.markForCheck(); }
    });
  }
  get resultadosFiltrados(): ReporteResultado[] {
    const f = this.filtros;
    const texto = (v: unknown) => String(v ?? '').toLocaleLowerCase('es');
    let filas = this.resultados.filter(r => texto(r.elemento).includes(texto(f.elemento)) && texto(r.detalle).includes(texto(f.detalle)) &&
      texto(r.promedio).includes(texto(f.promedio)) && texto(r.estado).includes(texto(f.estado)) && texto(r.observacion).includes(texto(f.observacion)));
    if (this.ordenCampo) { const campo = this.ordenCampo; filas = [...filas].sort((a,b) =>
      (this.ordenAscendente ? 1 : -1) * String(a[campo] ?? '').localeCompare(String(b[campo] ?? ''), 'es', { numeric: true, sensitivity: 'base' })); }
    return filas;
  }
  get resultadosPaginados(): ReporteResultado[] { return this.resultadosFiltrados.slice((this.paginaActual - 1) * this.tamanoPagina, this.paginaActual * this.tamanoPagina); }
  get totalPaginas(): number { return Math.max(1, Math.ceil(this.resultadosFiltrados.length / this.tamanoPagina)); }
  ordenar(campo: keyof ReporteResultado): void { this.ordenAscendente = this.ordenCampo === campo ? !this.ordenAscendente : true; this.ordenCampo = campo; this.paginaActual = 1; }
  paginaAnterior(): void { if (this.paginaActual > 1) this.paginaActual--; }
  paginaSiguiente(): void { if (this.paginaActual < this.totalPaginas) this.paginaActual++; }
  get tituloReporte(): string { return this.tipos.find(t => t.valor === this.tipo)?.etiqueta ?? 'Reporte'; }
  get filasExportar(): (string | number)[][] { return this.resultadosFiltrados.map(r => [r.elemento, r.detalle, r.promedio ?? '', r.estado, r.observacion]); }
  private get nombreArchivo(): string { return 'reporte-' + this.tipo + '-' + new Date().toISOString().slice(0,10); }
  async exportarPDF(): Promise<void> {
    if (!this.generado || !this.resultadosFiltrados.length || this.exportando) return;
    this.exportando = true; this.error = '';
    try {
      const [{ jsPDF }, { default: autoTable }] = await Promise.all([import('jspdf'), import('jspdf-autotable')]);
      const doc = new jsPDF({ orientation: 'landscape' });
      doc.setFontSize(16); doc.text('CRONOS - ' + this.tituloReporte, 14, 17);
      doc.setFontSize(9); doc.text('Periodo: ' + (this.fechaInicio || 'Sin inicio') + ' a ' + (this.fechaFin || 'Sin fin'), 14, 24);
      autoTable(doc, { startY: 30, head: [['Elemento','Detalle','Promedio','Estado','Observación']], body: this.filasExportar,
        styles: { fontSize: 8 }, headStyles: { fillColor: [11,45,92] } });
      doc.save(this.nombreArchivo + '.pdf');
    } catch { this.error = 'No se pudo generar el PDF.'; } finally { this.exportando = false; this.cdr.markForCheck(); }
  }
  async exportarExcel(): Promise<void> {
    if (!this.generado || !this.resultadosFiltrados.length || this.exportando) return;
    this.exportando = true; this.error = '';
    try {
      const { Workbook } = await import('exceljs');
      const libro = new Workbook(); const hoja = libro.addWorksheet('Reporte');
      hoja.columns = [
        { header: 'Elemento', key: 'elemento', width: 30 }, { header: 'Detalle', key: 'detalle', width: 36 },
        { header: 'Promedio', key: 'promedio', width: 15 }, { header: 'Estado', key: 'estado', width: 22 },
        { header: 'Observación', key: 'observacion', width: 55 }
      ];
      for (const r of this.resultadosFiltrados) hoja.addRow(r);
      hoja.getRow(1).font = { bold: true };
      hoja.autoFilter = { from: 'A1', to: 'E1' };
      const buffer = await libro.xlsx.writeBuffer();
      const blob = new Blob([new Uint8Array(buffer) as BlobPart], { type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' });
      const url = URL.createObjectURL(blob); const enlace = document.createElement('a');
      enlace.href = url; enlace.download = this.nombreArchivo + '.xlsx'; enlace.click(); URL.revokeObjectURL(url);
    } catch { this.error = 'No se pudo generar el Excel.'; } finally { this.exportando = false; this.cdr.markForCheck(); }
  }
}
