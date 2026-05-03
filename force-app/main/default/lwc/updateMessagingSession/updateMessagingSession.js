import { LightningElement } from 'lwc';
import Id from '@salesforce/user/Id';

export default class EmbeddedMessagingSetRecord extends LightningElement {
    connectedCallback() {
        const selectedEvent = new CustomEvent('Current_User_Id', {
            detail: {
                userId: Id
            },
            bubbles: true,
            composed: true
        });

        window.dispatchEvent(selectedEvent);
    }
}