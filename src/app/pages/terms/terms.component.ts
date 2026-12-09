import { Component, ChangeDetectionStrategy } from '@angular/core';


@Component({
  selector: 'app-terms',
  imports: [],
  templateUrl: './terms.component.html',
  changeDetection: ChangeDetectionStrategy.Eager,
  styleUrls: ['./terms.component.scss']
})
export class TermsComponent {
  lastUpdated = 'February 1, 2026';
}
