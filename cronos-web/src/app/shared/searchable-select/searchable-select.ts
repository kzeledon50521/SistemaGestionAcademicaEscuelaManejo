import { CommonModule } from '@angular/common';
import { Component, EventEmitter, HostListener, Input, OnChanges, Output, SimpleChanges } from '@angular/core';
import { FormsModule } from '@angular/forms';

@Component({
  selector: 'app-searchable-select',
  imports: [CommonModule, FormsModule],
  templateUrl: './searchable-select.html',
  styleUrl: './searchable-select.scss',
})
export class SearchableSelect implements OnChanges {
  @Input() items: readonly object[] = [];
  @Input() value: string | number | undefined = 0;
  @Input() valueField = '';
  @Input() labelField = '';
  @Input() emptyValue: string | number = 0;
  @Input() placeholder = 'Seleccione o busque';
  @Input() disabled = false;
  @Input() soloActivos = false;
  @Output() valueChange = new EventEmitter<string | number>();
  texto = '';
  filtro = '';
  abierto = false;
  private editando = false;

  ngOnChanges(changes: SimpleChanges): void {
    if (this.editando && (changes['value'] || changes['items'])) return;
    if (changes['value'] || changes['items']) this.sincronizarTexto();
  }

  get opcionesFiltradas(): object[] {
    const filtro = this.normalizar(this.filtro);
    return this.items.filter(item => (!this.soloActivos || Reflect.get(item, 'estado') === 'Activo') && this.valor(item) != null && this.normalizar(this.etiqueta(item)).includes(filtro));
  }

  enfocar(): void { this.abierto = true; this.filtro = ''; }
  escribir(texto: string): void {
    this.editando = true;
    this.texto = texto;
    this.filtro = texto;
    this.abierto = true;
    if (this.value !== this.emptyValue) {
      this.value = this.emptyValue;
      this.valueChange.emit(this.emptyValue);
    }
  }
  seleccionar(item: object): void {
    const valor = this.valor(item);
    if (valor == null) return;
    this.value = valor;
    this.texto = this.etiqueta(item);
    this.filtro = '';
    this.editando = false;
    this.abierto = false;
    this.valueChange.emit(valor);
  }
  elegirPrimero(evento: Event): void {
    if (!this.abierto || !this.opcionesFiltradas.length) return;
    evento.preventDefault();
    this.seleccionar(this.opcionesFiltradas[0]);
  }
  @HostListener('document:click')
  cerrar(): void {
    this.abierto = false;
    this.editando = false;
    this.sincronizarTexto();
  }
  private sincronizarTexto(): void {
    const item = this.items.find(elemento => this.valor(elemento) === this.value);
    this.texto = item ? this.etiqueta(item) : '';
    this.filtro = '';
  }
  private valor(item: object): string | number | undefined {
    return Reflect.get(item, this.valueField) as string | number | undefined;
  }
  etiqueta(item: object): string { return String(Reflect.get(item, this.labelField) ?? ''); }
  private normalizar(texto: string): string {
    return texto.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().trim();
  }
}
