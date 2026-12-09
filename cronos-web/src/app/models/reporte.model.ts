export interface ReporteResultado {
  elemento: string;
  detalle: string;
  promedio: number | null;
  estado: string;
  observacion: string;
}
export interface ReporteFiltros {
  tipo: string;
  idCursoPaquete?: number;
  idInstructor?: number;
  fechaInicio?: string;
  fechaFin?: string;
}

